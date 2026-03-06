package com.receiptsplitter.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Divider
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.receiptsplitter.ui.viewmodel.ReceiptViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TipCalculatorScreen(
    receiptViewModel: ReceiptViewModel,
    onNavigateBack: () -> Unit,
    onNavigateToSummary: () -> Unit,
    standalone: Boolean = false,
    currencySymbol: String = "$",
    defaultTipPercentage: Double = 18.0
) {
    val receiptData by receiptViewModel.receiptData.collectAsState()
    val tipPercentage by receiptViewModel.tipPercentage.collectAsState()
    val customTipAmount by receiptViewModel.customTipAmount.collectAsState()
    val useCustomTip by receiptViewModel.useCustomTip.collectAsState()

    // Auto-select default tip on first load
    val hasInitialized = remember { mutableStateOf(false) }
    if (!hasInitialized.value) {
        receiptViewModel.setTipPercentage(defaultTipPercentage)
        hasInitialized.value = true
    }

    val presetPercentages = listOf(10.0, 15.0, 18.0, 20.0, 25.0)
    val subtotal = receiptData.subtotal
    // Compute tip reactively from collected state so Compose tracks all dependencies
    val tipAmount = if (useCustomTip) customTipAmount else subtotal * (tipPercentage / 100.0)
    val totalWithTip = subtotal + receiptData.tax + tipAmount

    var customTipText by remember { mutableStateOf(if (customTipAmount > 0) customTipAmount.toString() else "") }
    var standaloneSubtotal by remember { mutableStateOf("") }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Tip Calculator") },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.primaryContainer,
                    titleContentColor = MaterialTheme.colorScheme.onPrimaryContainer
                )
            )
        }
    ) { paddingValues ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(16.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // Standalone mode: enter subtotal manually
            if (standalone) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.surfaceVariant
                    )
                ) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        Text(
                            "Bill Amount",
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        OutlinedTextField(
                            value = standaloneSubtotal,
                            onValueChange = {
                                standaloneSubtotal = it
                                it.toDoubleOrNull()?.let { value ->
                                    receiptViewModel.updateSubtotal(value)
                                }
                            },
                            label = { Text("Subtotal") },
                            prefix = { Text(currencySymbol) },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            }

            // Bill summary
            if (!standalone && subtotal > 0) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.surfaceVariant
                    )
                ) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        Text(
                            "Bill Summary",
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        SummaryRow("Subtotal", subtotal, currencySymbol)
                        SummaryRow("Tax", receiptData.tax, currencySymbol)
                    }
                }
            }

            // Tip selection
            Card(
                modifier = Modifier.fillMaxWidth(),
                colors = CardDefaults.cardColors(
                    containerColor = MaterialTheme.colorScheme.surfaceVariant
                )
            ) {
                Column(modifier = Modifier.padding(16.dp)) {
                    Text(
                        "Select Tip",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold
                    )
                    Spacer(modifier = Modifier.height(12.dp))

                    // Preset percentage chips
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        presetPercentages.forEach { pct ->
                            FilterChip(
                                selected = !useCustomTip && tipPercentage == pct,
                                onClick = {
                                    receiptViewModel.setTipPercentage(pct)
                                    customTipText = ""
                                },
                                label = { Text("${pct.toInt()}%") },
                                colors = FilterChipDefaults.filterChipColors(
                                    selectedContainerColor = MaterialTheme.colorScheme.primary,
                                    selectedLabelColor = MaterialTheme.colorScheme.onPrimary
                                )
                            )
                        }
                    }

                    Spacer(modifier = Modifier.height(12.dp))

                    // Custom tip input
                    OutlinedTextField(
                        value = customTipText,
                        onValueChange = {
                            customTipText = it
                            val amount = it.toDoubleOrNull()
                            if (amount != null && amount >= 0) {
                                receiptViewModel.setCustomTipAmount(amount)
                            } else if (it.isEmpty()) {
                                receiptViewModel.setUseCustomTip(false)
                            }
                        },
                        label = { Text("Custom Tip Amount") },
                        prefix = { Text(currencySymbol) },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    if (subtotal > 0) {
                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            "Tip: $currencySymbol${String.format("%.2f", tipAmount)} (${String.format("%.1f", if (subtotal > 0) (tipAmount / subtotal) * 100 else 0.0)}%)",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.primary,
                            fontWeight = FontWeight.Medium
                        )
                    }
                }
            }

            // Total with tip
            if (subtotal > 0) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.primaryContainer
                    )
                ) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        SummaryRow("Subtotal", subtotal, currencySymbol)
                        SummaryRow("Tax", receiptData.tax, currencySymbol)
                        SummaryRow("Tip", tipAmount, currencySymbol)
                        Spacer(modifier = Modifier.height(4.dp))
                        Divider()
                        Spacer(modifier = Modifier.height(4.dp))
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text(
                                "Total",
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.Bold
                            )
                            Text(
                                "$currencySymbol${String.format("%.2f", totalWithTip)}",
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.primary
                            )
                        }
                    }
                }
            }

            // Continue button (only in split flow, not standalone)
            if (!standalone) {
                Spacer(modifier = Modifier.height(8.dp))
                Button(
                    onClick = onNavigateToSummary,
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("View Split Summary")
                    Spacer(modifier = Modifier.width(8.dp))
                    Icon(Icons.AutoMirrored.Filled.ArrowForward, contentDescription = null)
                }
            }

            Spacer(modifier = Modifier.height(16.dp))
        }
    }
}

@Composable
fun SummaryRow(label: String, amount: Double, currencySymbol: String = "$") {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 2.dp),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(label, style = MaterialTheme.typography.bodyLarge)
        Text(
            "$currencySymbol${String.format("%.2f", amount)}",
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.Medium
        )
    }
}
