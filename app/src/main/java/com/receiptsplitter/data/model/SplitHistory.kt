package com.receiptsplitter.data.model

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "split_history")
data class SplitHistory(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0,
    val timestamp: Long = System.currentTimeMillis(),
    val groupName: String = "",
    val personNames: List<String> = emptyList(),
    val personResults: String = "", // JSON of List<PersonSplitResult>
    val totalAmount: Double = 0.0,
    val subtotal: Double = 0.0,
    val tax: Double = 0.0,
    val tip: Double = 0.0
)

/**
 * Represents one person's share in a split (serialized to JSON in SplitHistory.personResults)
 */
data class PersonSplitResult(
    val personName: String,
    val itemsSubtotal: Double,
    val taxShare: Double,
    val tipShare: Double,
    val total: Double,
    val items: List<PersonItemResult> = emptyList()
)

data class PersonItemResult(
    val name: String,
    val price: Double,
    val shareCount: Int = 1
)
