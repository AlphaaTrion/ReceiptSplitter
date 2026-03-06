package com.receiptsplitter.ui.viewmodel

import android.app.Application
import android.net.Uri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.receiptsplitter.data.model.ReceiptData
import com.receiptsplitter.data.model.ReceiptItem
import com.receiptsplitter.ocr.TextRecognitionHelper
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

data class SplitResult(
    val personName: String,
    val items: List<ReceiptItem>,
    val itemsSubtotal: Double,
    val taxShare: Double,
    val tipShare: Double,
    val total: Double
)

class ReceiptViewModel(application: Application) : AndroidViewModel(application) {

    private val ocrHelper = TextRecognitionHelper()

    private val _receiptData = MutableStateFlow(ReceiptData())
    val receiptData: StateFlow<ReceiptData> = _receiptData.asStateFlow()

    private val _isProcessing = MutableStateFlow(false)
    val isProcessing: StateFlow<Boolean> = _isProcessing.asStateFlow()

    private val _errorMessage = MutableStateFlow<String?>(null)
    val errorMessage: StateFlow<String?> = _errorMessage.asStateFlow()

    private val _imageUri = MutableStateFlow<Uri?>(null)
    val imageUri: StateFlow<Uri?> = _imageUri.asStateFlow()

    private val _tipPercentage = MutableStateFlow(18.0)
    val tipPercentage: StateFlow<Double> = _tipPercentage.asStateFlow()

    private val _customTipAmount = MutableStateFlow(0.0)
    val customTipAmount: StateFlow<Double> = _customTipAmount.asStateFlow()

    private val _useCustomTip = MutableStateFlow(false)
    val useCustomTip: StateFlow<Boolean> = _useCustomTip.asStateFlow()

    private val _splitResults = MutableStateFlow<List<SplitResult>>(emptyList())
    val splitResults: StateFlow<List<SplitResult>> = _splitResults.asStateFlow()

    fun processImage(uri: Uri) {
        _imageUri.value = uri
        _isProcessing.value = true
        _errorMessage.value = null

        viewModelScope.launch {
            try {
                val context = getApplication<Application>().applicationContext

                // For content:// URIs (gallery), copy to a local temp file first
                // to avoid permission issues. For file:// URIs (camera), use directly.
                val localFile = if (uri.scheme == "content") {
                    withContext(Dispatchers.IO) {
                        val tempFile = File(context.cacheDir, "ocr_input_${System.currentTimeMillis()}.jpg")
                        context.contentResolver.openInputStream(uri)?.use { input ->
                            tempFile.outputStream().use { output ->
                                input.copyTo(output)
                            }
                        }
                        if (tempFile.exists() && tempFile.length() > 0) tempFile
                        else null
                    }
                } else {
                    // file:// URI - extract the file path directly
                    uri.path?.let { File(it) }?.takeIf { it.exists() && it.length() > 0 }
                }

                if (localFile == null) {
                    _errorMessage.value = "Could not read the image. Please try again."
                    _receiptData.value = ReceiptData()
                    return@launch
                }

                val data = ocrHelper.recognizeTextFromFile(localFile)
                // Always compute subtotal from the parsed items so it stays in sync
                val computedSubtotal = data.items.sumOf { it.price * it.quantity }
                _receiptData.value = data.copy(subtotal = computedSubtotal)

                // Clean up temp file if we created one
                if (uri.scheme == "content") {
                    localFile.delete()
                }
            } catch (e: Throwable) {
                // Catch Throwable to handle OOM and other errors
                _errorMessage.value = "Failed to process receipt: ${e.message ?: "Unknown error"}"
                _receiptData.value = ReceiptData()
            } finally {
                _isProcessing.value = false
            }
        }
    }

    fun updateReceiptItems(items: List<ReceiptItem>) {
        _receiptData.value = _receiptData.value.copy(items = items)
    }

    fun addItem(name: String, price: Double) {
        val currentItems = _receiptData.value.items.toMutableList()
        val newId = (currentItems.maxOfOrNull { it.id } ?: -1) + 1
        currentItems.add(ReceiptItem(id = newId, name = name, price = price))
        _receiptData.value = _receiptData.value.copy(
            items = currentItems,
            subtotal = currentItems.sumOf { it.price * it.quantity }
        )
    }

    fun removeItem(item: ReceiptItem) {
        val currentItems = _receiptData.value.items.toMutableList()
        currentItems.remove(item)
        _receiptData.value = _receiptData.value.copy(
            items = currentItems,
            subtotal = currentItems.sumOf { it.price * it.quantity }
        )
    }

    fun updateItem(updatedItem: ReceiptItem) {
        val currentItems = _receiptData.value.items.toMutableList()
        val index = currentItems.indexOfFirst { it.id == updatedItem.id }
        if (index >= 0) {
            currentItems[index] = updatedItem
            _receiptData.value = _receiptData.value.copy(
                items = currentItems,
                subtotal = currentItems.sumOf { it.price * it.quantity }
            )
        }
    }

    fun updateTax(tax: Double) {
        _receiptData.value = _receiptData.value.copy(tax = tax)
    }

    fun updateSubtotal(subtotal: Double) {
        _receiptData.value = _receiptData.value.copy(subtotal = subtotal)
    }

    fun setTipPercentage(percentage: Double) {
        _tipPercentage.value = percentage
        _useCustomTip.value = false
    }

    fun setCustomTipAmount(amount: Double) {
        _customTipAmount.value = amount
        _useCustomTip.value = true
    }

    fun setUseCustomTip(useCustom: Boolean) {
        _useCustomTip.value = useCustom
    }

    fun getTipAmount(): Double {
        return if (_useCustomTip.value) {
            _customTipAmount.value
        } else {
            _receiptData.value.subtotal * (_tipPercentage.value / 100.0)
        }
    }

    fun assignPersonToItem(itemId: Int, personName: String) {
        val currentItems = _receiptData.value.items.toMutableList()
        val index = currentItems.indexOfFirst { it.id == itemId }
        if (index >= 0) {
            val item = currentItems[index]
            if (!item.assignedPersons.contains(personName)) {
                currentItems[index] = item.copy(assignedPersons = item.assignedPersons + personName)
                _receiptData.value = _receiptData.value.copy(items = currentItems)
            }
        }
    }

    fun unassignPersonFromItem(itemId: Int, personName: String) {
        val currentItems = _receiptData.value.items.toMutableList()
        val index = currentItems.indexOfFirst { it.id == itemId }
        if (index >= 0) {
            val item = currentItems[index]
            currentItems[index] = item.copy(assignedPersons = item.assignedPersons - personName)
            _receiptData.value = _receiptData.value.copy(items = currentItems)
        }
    }

    fun calculateSplit(personNames: List<String>) {
        val receipt = _receiptData.value
        val tipAmount = getTipAmount()
        val results = mutableListOf<SplitResult>()

        for (person in personNames) {
            val personItems = receipt.items.filter { it.assignedPersons.contains(person) }
            var itemsSubtotal = 0.0

            for (item in personItems) {
                // Split item cost among all assigned persons
                val shareCount = item.assignedPersons.size
                if (shareCount > 0) {
                    itemsSubtotal += (item.price * item.quantity) / shareCount
                }
            }

            // Proportional tax and tip based on person's share of subtotal
            val totalItemsCost = receipt.items.sumOf { item ->
                if (item.assignedPersons.isNotEmpty()) {
                    item.price * item.quantity
                } else {
                    0.0
                }
            }

            val proportion = if (totalItemsCost > 0) itemsSubtotal / totalItemsCost else 0.0
            val taxShare = receipt.tax * proportion
            val tipShare = tipAmount * proportion

            results.add(
                SplitResult(
                    personName = person,
                    items = personItems,
                    itemsSubtotal = Math.round(itemsSubtotal * 100.0) / 100.0,
                    taxShare = Math.round(taxShare * 100.0) / 100.0,
                    tipShare = Math.round(tipShare * 100.0) / 100.0,
                    total = Math.round((itemsSubtotal + taxShare + tipShare) * 100.0) / 100.0
                )
            )
        }

        _splitResults.value = results
    }

    fun resetReceipt() {
        _receiptData.value = ReceiptData()
        _imageUri.value = null
        _tipPercentage.value = 18.0
        _customTipAmount.value = 0.0
        _useCustomTip.value = false
        _splitResults.value = emptyList()
        _errorMessage.value = null
    }

    fun loadItemsForReSplit(items: List<ReceiptItem>, tax: Double) {
        // Assign sequential IDs to items
        val itemsWithIds = items.mapIndexed { index, item ->
            item.copy(id = index, assignedPersons = emptyList())
        }
        val subtotal = itemsWithIds.sumOf { it.price * it.quantity }
        _receiptData.value = ReceiptData(
            items = itemsWithIds,
            subtotal = subtotal,
            tax = tax
        )
        _tipPercentage.value = 18.0
        _customTipAmount.value = 0.0
        _useCustomTip.value = false
        _splitResults.value = emptyList()
        _errorMessage.value = null
    }

    fun getImagePath(): String? {
        val uri = _imageUri.value ?: return null
        return if (uri.scheme == "file") uri.path else null
    }

    fun clearError() {
        _errorMessage.value = null
    }

    override fun onCleared() {
        super.onCleared()
        ocrHelper.close()
    }
}
