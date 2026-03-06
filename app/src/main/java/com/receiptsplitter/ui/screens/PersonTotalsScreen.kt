package com.receiptsplitter.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.FilterList
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.receiptsplitter.ui.components.PersonAvatar
import com.receiptsplitter.ui.viewmodel.HistoryViewModel
import com.receiptsplitter.ui.viewmodel.PersonTotal
import com.receiptsplitter.ui.viewmodel.TimePeriod

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PersonTotalsScreen(
    historyViewModel: HistoryViewModel,
    onNavigateBack: () -> Unit,
    currencySymbol: String = "$"
) {
    val history by historyViewModel.history.collectAsState()
    val timePeriod by historyViewModel.timePeriod.collectAsState()
    val selectedGroup by historyViewModel.selectedGroup.collectAsState()
    val allGroups by historyViewModel.allGroupNames.collectAsState()

    val personTotals = remember(history) {
        historyViewModel.getPersonTotals(history)
    }
    val maxTotal = remember(personTotals) {
        personTotals.maxOfOrNull { it.totalPaid } ?: 1.0
    }

    var showTimePeriodMenu by remember { mutableStateOf(false) }
    var showGroupMenu by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Person Totals") },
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
                .padding(horizontal = 16.dp)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                FilterChip(
                    selected = timePeriod != TimePeriod.ALL_TIME,
                    onClick = { showTimePeriodMenu = true },
                    label = { Text(timePeriod.label) },
                    leadingIcon = {
                        Icon(Icons.Default.FilterList, contentDescription = null,
                            modifier = Modifier.height(18.dp))
                    }
                )
                DropdownMenu(
                    expanded = showTimePeriodMenu,
                    onDismissRequest = { showTimePeriodMenu = false }
                ) {
                    TimePeriod.entries.forEach { period ->
                        DropdownMenuItem(
                            text = { Text(period.label) },
                            onClick = {
                                historyViewModel.setTimePeriod(period)
                                showTimePeriodMenu = false
                            }
                        )
                    }
                }

                FilterChip(
                    selected = selectedGroup != null,
                    onClick = { showGroupMenu = true },
                    label = { Text(selectedGroup ?: "All Groups") }
                )
                DropdownMenu(
                    expanded = showGroupMenu,
                    onDismissRequest = { showGroupMenu = false }
                ) {
                    DropdownMenuItem(
                        text = { Text("All Groups") },
                        onClick = {
                            historyViewModel.setSelectedGroup(null)
                            showGroupMenu = false
                        }
                    )
                    allGroups.forEach { group ->
                        DropdownMenuItem(
                            text = { Text(group) },
                            onClick = {
                                historyViewModel.setSelectedGroup(group)
                                showGroupMenu = false
                            }
                        )
                    }
                }
            }

            if (personTotals.isNotEmpty()) {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.primaryContainer
                    )
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(16.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            "Combined Total",
                            style = MaterialTheme.typography.titleSmall,
                            color = MaterialTheme.colorScheme.onPrimaryContainer
                        )
                        val grandTotal = personTotals.sumOf { it.totalPaid }
                        Text(
                            "$currencySymbol${String.format("%.2f", grandTotal)}",
                            style = MaterialTheme.typography.headlineLarge,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.onPrimaryContainer
                        )
                        Text(
                            "${personTotals.size} people across ${history.size} split${if (history.size != 1) "s" else ""}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.7f)
                        )
                    }
                }
                Spacer(modifier = Modifier.height(12.dp))
            }

            if (personTotals.isEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(32.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center
                ) {
                    Text(
                        "No data yet",
                        style = MaterialTheme.typography.titleLarge,
                        textAlign = TextAlign.Center,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    Text(
                        "Complete splits to see person totals here",
                        style = MaterialTheme.typography.bodyMedium,
                        textAlign = TextAlign.Center,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            } else {
                LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(personTotals) { person ->
                        PersonTotalCard(person = person, maxTotal = maxTotal, currencySymbol = currencySymbol)
                    }
                    item { Spacer(modifier = Modifier.height(16.dp)) }
                }
            }
        }
    }
}

@Composable
fun PersonTotalCard(person: PersonTotal, maxTotal: Double, currencySymbol: String = "$") {
    Card(
        modifier = Modifier.fillMaxWidth(),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(modifier = Modifier.fillMaxWidth().padding(16.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    PersonAvatar(name = person.personName, size = 32.dp, fontSize = 14.sp)
                    Spacer(modifier = Modifier.size(8.dp))
                    Column {
                        Text(person.personName, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                        Text("${person.splitCount} split${if (person.splitCount != 1) "s" else ""}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
                Text("$currencySymbol${String.format("%.2f", person.totalPaid)}",
                    style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.primary)
            }
            Spacer(modifier = Modifier.height(8.dp))
            val progress = if (maxTotal > 0) (person.totalPaid / maxTotal).toFloat() else 0f
            LinearProgressIndicator(
                progress = { progress },
                modifier = Modifier.fillMaxWidth().height(6.dp),
                color = MaterialTheme.colorScheme.primary,
                trackColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.1f)
            )
            val avgPerSplit = if (person.splitCount > 0) person.totalPaid / person.splitCount else 0.0
            Text("Avg: $currencySymbol${String.format("%.2f", avgPerSplit)} per split",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 4.dp))
        }
    }
}
