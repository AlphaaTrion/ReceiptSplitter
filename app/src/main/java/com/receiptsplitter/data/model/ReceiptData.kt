package com.receiptsplitter.data.model

data class ReceiptData(
    val items: List<ReceiptItem> = emptyList(),
    val subtotal: Double = 0.0,
    val tax: Double = 0.0,
    val total: Double = 0.0
)
