package com.receiptsplitter.ui.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import com.receiptsplitter.data.db.AppDatabase
import com.receiptsplitter.data.model.HistoryReceiptItem
import com.receiptsplitter.data.model.PersonItemResult
import com.receiptsplitter.data.model.PersonSplitResult
import com.receiptsplitter.data.model.SplitHistory
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.util.Calendar

enum class TimePeriod(val label: String) {
    WEEK("Past Week"),
    MONTH("Past Month"),
    THREE_MONTHS("Past 3 Months"),
    SIX_MONTHS("Past 6 Months"),
    YEAR("Past Year"),
    ALL_TIME("All Time")
}

data class PersonTotal(
    val personName: String,
    val totalPaid: Double,
    val splitCount: Int
)

class HistoryViewModel(application: Application) : AndroidViewModel(application) {

    private val historyDao = AppDatabase.getDatabase(application).splitHistoryDao()
    private val gson = Gson()

    private val _timePeriod = MutableStateFlow(TimePeriod.ALL_TIME)
    val timePeriod: StateFlow<TimePeriod> = _timePeriod.asStateFlow()

    private val _selectedGroup = MutableStateFlow<String?>(null)
    val selectedGroup: StateFlow<String?> = _selectedGroup.asStateFlow()

    val allGroupNames: StateFlow<List<String>> = historyDao.getAllGroupNames()
        .stateIn(viewModelScope, SharingStarted.Lazily, emptyList())

    @OptIn(ExperimentalCoroutinesApi::class)
    val history: StateFlow<List<SplitHistory>> = combine(_timePeriod, _selectedGroup) { period, group ->
        Pair(period, group)
    }.flatMapLatest { (period, group) ->
        val startTime = getStartTime(period)
        if (group != null && group.isNotBlank()) {
            if (startTime > 0) {
                historyDao.getHistoryByGroupSince(group, startTime)
            } else {
                historyDao.getHistoryByGroup(group)
            }
        } else {
            if (startTime > 0) {
                historyDao.getHistorySince(startTime)
            } else {
                historyDao.getAllHistory()
            }
        }
    }.stateIn(viewModelScope, SharingStarted.Lazily, emptyList())

    fun setTimePeriod(period: TimePeriod) {
        _timePeriod.value = period
    }

    fun setSelectedGroup(group: String?) {
        _selectedGroup.value = group
    }

    fun saveSplitToHistory(
        groupName: String,
        personNames: List<String>,
        results: List<SplitResult>,
        subtotal: Double,
        tax: Double,
        tip: Double,
        receiptImagePath: String? = null,
        items: List<com.receiptsplitter.data.model.ReceiptItem> = emptyList()
    ) {
        viewModelScope.launch {
            val personResults = results.map { result ->
                PersonSplitResult(
                    personName = result.personName,
                    itemsSubtotal = result.itemsSubtotal,
                    taxShare = result.taxShare,
                    tipShare = result.tipShare,
                    total = result.total,
                    items = result.items.map { item ->
                        PersonItemResult(
                            name = item.name,
                            price = item.price,
                            shareCount = item.assignedPersons.size
                        )
                    }
                )
            }

            // Save items for potential re-splitting
            val itemsJsonStr = if (items.isNotEmpty()) {
                gson.toJson(items.map { HistoryReceiptItem(it.name, it.price, it.quantity) })
            } else ""

            val history = SplitHistory(
                timestamp = System.currentTimeMillis(),
                groupName = groupName,
                personNames = personNames,
                personResults = gson.toJson(personResults),
                totalAmount = results.sumOf { it.total },
                subtotal = subtotal,
                tax = tax,
                tip = tip,
                receiptImagePath = receiptImagePath,
                itemsJson = itemsJsonStr
            )

            historyDao.insertHistory(history)
        }
    }

    fun updateHistoryEntry(history: SplitHistory) {
        viewModelScope.launch {
            historyDao.updateHistory(history)
        }
    }

    fun parseHistoryItems(json: String): List<HistoryReceiptItem> {
        return try {
            if (json.isBlank()) return emptyList()
            val type = object : TypeToken<List<HistoryReceiptItem>>() {}.type
            gson.fromJson(json, type) ?: emptyList()
        } catch (e: Exception) {
            emptyList()
        }
    }

    fun serializeHistoryItems(items: List<HistoryReceiptItem>): String {
        return gson.toJson(items)
    }

    fun deleteHistoryEntry(history: SplitHistory) {
        viewModelScope.launch {
            historyDao.deleteHistory(history)
        }
    }

    fun clearAllHistory() {
        viewModelScope.launch {
            historyDao.deleteAllHistory()
        }
    }

    fun parsePersonResults(json: String): List<PersonSplitResult> {
        return try {
            val type = object : TypeToken<List<PersonSplitResult>>() {}.type
            gson.fromJson(json, type) ?: emptyList()
        } catch (e: Exception) {
            emptyList()
        }
    }

    fun getPersonTotals(historyList: List<SplitHistory>): List<PersonTotal> {
        val personMap = mutableMapOf<String, Pair<Double, Int>>()

        for (entry in historyList) {
            val results = parsePersonResults(entry.personResults)
            for (person in results) {
                val current = personMap.getOrDefault(person.personName, Pair(0.0, 0))
                personMap[person.personName] = Pair(
                    current.first + person.total,
                    current.second + 1
                )
            }
        }

        return personMap.map { (name, data) ->
            PersonTotal(
                personName = name,
                totalPaid = Math.round(data.first * 100.0) / 100.0,
                splitCount = data.second
            )
        }.sortedByDescending { it.totalPaid }
    }

    private fun getStartTime(period: TimePeriod): Long {
        if (period == TimePeriod.ALL_TIME) return 0

        val cal = Calendar.getInstance()
        when (period) {
            TimePeriod.WEEK -> cal.add(Calendar.DAY_OF_YEAR, -7)
            TimePeriod.MONTH -> cal.add(Calendar.MONTH, -1)
            TimePeriod.THREE_MONTHS -> cal.add(Calendar.MONTH, -3)
            TimePeriod.SIX_MONTHS -> cal.add(Calendar.MONTH, -6)
            TimePeriod.YEAR -> cal.add(Calendar.YEAR, -1)
            TimePeriod.ALL_TIME -> {} // Already handled
        }
        return cal.timeInMillis
    }
}
