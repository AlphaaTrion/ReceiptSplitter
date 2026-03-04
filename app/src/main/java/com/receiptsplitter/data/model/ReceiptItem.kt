package com.receiptsplitter.data.model

data class ReceiptItem(
    val id: Int = 0,
    val name: String,
    val price: Double,
    val quantity: Int = 1,
    val assignedPersons: MutableList<String> = mutableListOf()
)
