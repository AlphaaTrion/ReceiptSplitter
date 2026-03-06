package com.receiptsplitter

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.lifecycle.ViewModelProvider
import androidx.navigation.compose.rememberNavController
import com.receiptsplitter.ui.navigation.NavGraph
import com.receiptsplitter.ui.theme.ReceiptSplitterTheme
import com.receiptsplitter.ui.viewmodel.HistoryViewModel
import com.receiptsplitter.ui.viewmodel.ProfileViewModel
import com.receiptsplitter.ui.viewmodel.ReceiptViewModel
import com.receiptsplitter.ui.viewmodel.SettingsViewModel

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        val receiptViewModel = ViewModelProvider(this)[ReceiptViewModel::class.java]
        val profileViewModel = ViewModelProvider(this)[ProfileViewModel::class.java]
        val historyViewModel = ViewModelProvider(this)[HistoryViewModel::class.java]
        val settingsViewModel = ViewModelProvider(this)[SettingsViewModel::class.java]

        setContent {
            val isDarkMode by settingsViewModel.isDarkMode.collectAsState()
            val currency by settingsViewModel.currency.collectAsState()

            ReceiptSplitterTheme(darkTheme = isDarkMode) {
                val navController = rememberNavController()
                NavGraph(
                    navController = navController,
                    receiptViewModel = receiptViewModel,
                    profileViewModel = profileViewModel,
                    historyViewModel = historyViewModel,
                    settingsViewModel = settingsViewModel,
                    isDarkMode = isDarkMode,
                    onToggleDarkMode = { settingsViewModel.toggleDarkMode() },
                    currencySymbol = currency.symbol
                )
            }
        }
    }
}
