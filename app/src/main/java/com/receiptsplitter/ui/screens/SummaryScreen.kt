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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Save
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Divider
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.receiptsplitter.ui.components.PersonAvatar
import com.receiptsplitter.ui.viewmodel.HistoryViewModel
import com.receiptsplitter.ui.viewmodel.ProfileViewModel
import com.receiptsplitter.ui.viewmodel.ReceiptViewModel
import com.receiptsplitter.ui.viewmodel.SplitResult
import android.content.Intent
import androidx.compose.ui.unit.sp

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SummaryScreen(
    receiptViewModel: ReceiptViewModel,
    historyViewModel: HistoryViewModel,
    profileViewModel: ProfileViewModel,
    groupName: String,
    personNames: List<String>,
    onNavigateBack: () -> Unit,
    onNavigateHome: () -> Unit,
    currencySymbol: String = "$"
) {
    val splitResults by receiptViewModel.splitResults.collectAsState()
    val context = LocalContext.current
    var showSaveProfileDialog by remember { mutableStateOf(false) }
    var profileNameInput by remember { mutableStateOf("") }
    var profileSaved by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Split Summary") },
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
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // Grand total overview
            item {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.primaryContainer
                    )
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(20.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            "Total Bill",
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onPrimaryContainer
                        )
                        val grandTotal = splitResults.sumOf { it.total }
                        Text(
                            "$currencySymbol${String.format("%.2f", grandTotal)}",
                            style = MaterialTheme.typography.displayLarge,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.onPrimaryContainer
                        )
                        Text(
                            "Split between ${splitResults.size} people",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.7f)
                        )
                    }
                }
            }

            // Individual breakdowns
            items(splitResults) { result ->
                PersonSummaryCard(result, currencySymbol)
            }

            // Share button
            item {
                Spacer(modifier = Modifier.height(8.dp))
                OutlinedButton(
                    onClick = {
                        val shareText = buildShareText(splitResults, currencySymbol)
                        val sendIntent = Intent().apply {
                            action = Intent.ACTION_SEND
                            putExtra(Intent.EXTRA_TEXT, shareText)
                            type = "text/plain"
                        }
                        val shareIntent = Intent.createChooser(sendIntent, "Share Split")
                        context.startActivity(shareIntent)
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Default.Share, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Share Summary")
                }
            }

            // Save as profile button (only for quick groups that haven't been saved yet)
            if (groupName == "Quick Group" && !profileSaved) {
                item {
                    OutlinedButton(
                        onClick = { showSaveProfileDialog = true },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Default.Save, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Save Group as Profile")
                    }
                }
            }

            // New split button
            item {
                Button(
                    onClick = {
                        // Save split to history before resetting
                        val receiptData = receiptViewModel.receiptData.value
                        historyViewModel.saveSplitToHistory(
                            groupName = groupName,
                            personNames = personNames,
                            results = splitResults,
                            subtotal = receiptData.subtotal,
                            tax = receiptData.tax,
                            tip = receiptViewModel.getTipAmount(),
                            receiptImagePath = receiptViewModel.getImagePath(),
                            items = receiptData.items
                        )
                        receiptViewModel.resetReceipt()
                        onNavigateHome()
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Default.Home, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("New Split")
                }
                Spacer(modifier = Modifier.height(16.dp))
            }
        }
    }

    // Save as profile dialog
    if (showSaveProfileDialog) {
        AlertDialog(
            onDismissRequest = { showSaveProfileDialog = false },
            title = { Text("Save as Profile") },
            text = {
                OutlinedTextField(
                    value = profileNameInput,
                    onValueChange = { profileNameInput = it },
                    label = { Text("Profile Name") },
                    placeholder = { Text("e.g. Friday Crew") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        if (profileNameInput.isNotBlank()) {
                            profileViewModel.createProfile(profileNameInput.trim(), personNames)
                            profileSaved = true
                            showSaveProfileDialog = false
                            profileNameInput = ""
                        }
                    },
                    enabled = profileNameInput.isNotBlank()
                ) {
                    Text("Save")
                }
            },
            dismissButton = {
                TextButton(onClick = { showSaveProfileDialog = false }) {
                    Text("Cancel")
                }
            }
        )
    }
}

@Composable
fun PersonSummaryCard(result: SplitResult, currencySymbol: String = "$") {
    Card(
        modifier = Modifier.fillMaxWidth(),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceVariant
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp)
        ) {
            // Person header
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    PersonAvatar(name = result.personName, size = 32.dp, fontSize = 14.sp)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        result.personName,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold
                    )
                }
                Text(
                    "$currencySymbol${String.format("%.2f", result.total)}",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.primary
                )
            }

            Spacer(modifier = Modifier.height(12.dp))

            // Items list
            result.items.forEach { item ->
                val shareCount = item.assignedPersons.size
                val sharePrice = item.price / shareCount
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 2.dp),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(
                        text = if (shareCount > 1) "${item.name} (1/${shareCount})" else item.name,
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.weight(1f)
                    )
                    Text(
                        "$currencySymbol${String.format("%.2f", sharePrice)}",
                        style = MaterialTheme.typography.bodyMedium
                    )
                }
            }

            Spacer(modifier = Modifier.height(8.dp))
            Divider()
            Spacer(modifier = Modifier.height(8.dp))

            // Subtotal, tax, tip
            SummaryDetailRow("Items", result.itemsSubtotal, currencySymbol)
            SummaryDetailRow("Tax", result.taxShare, currencySymbol)
            SummaryDetailRow("Tip", result.tipShare, currencySymbol)

            Spacer(modifier = Modifier.height(4.dp))
            Divider()
            Spacer(modifier = Modifier.height(4.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    "Total",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    "$currencySymbol${String.format("%.2f", result.total)}",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.primary
                )
            }
        }
    }
}

@Composable
fun SummaryDetailRow(label: String, amount: Double, currencySymbol: String = "$") {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 1.dp),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(
            label,
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        Text(
            "$currencySymbol${String.format("%.2f", amount)}",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

private fun buildShareText(results: List<SplitResult>, currencySymbol: String = "$"): String {
    val sb = StringBuilder()
    sb.appendLine("Receipt Split Summary")
    sb.appendLine("=" .repeat(30))
    sb.appendLine()

    results.forEach { result ->
        sb.appendLine("${result.personName}: $currencySymbol${String.format("%.2f", result.total)}")
        result.items.forEach { item ->
            val shareCount = item.assignedPersons.size
            val sharePrice = item.price / shareCount
            val itemLabel = if (shareCount > 1) "  ${item.name} (1/${shareCount})" else "  ${item.name}"
            sb.appendLine("$itemLabel - $currencySymbol${String.format("%.2f", sharePrice)}")
        }
        sb.appendLine("  Tax: $currencySymbol${String.format("%.2f", result.taxShare)}")
        sb.appendLine("  Tip: $currencySymbol${String.format("%.2f", result.tipShare)}")
        sb.appendLine()
    }

    val grandTotal = results.sumOf { it.total }
    sb.appendLine("Grand Total: $currencySymbol${String.format("%.2f", grandTotal)}")
    sb.appendLine()
    sb.appendLine("Split with Receipt Splitter")

    return sb.toString()
}
