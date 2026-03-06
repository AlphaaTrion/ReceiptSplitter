package com.receiptsplitter.ui.navigation

import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import com.receiptsplitter.data.model.HistoryReceiptItem
import com.receiptsplitter.data.model.ReceiptItem
import com.receiptsplitter.ui.screens.AssignItemsScreen
import com.receiptsplitter.ui.screens.HistoryDetailScreen
import com.receiptsplitter.ui.screens.HistoryScreen
import com.receiptsplitter.ui.screens.HomeScreen
import com.receiptsplitter.ui.screens.PersonTotalsScreen
import com.receiptsplitter.ui.screens.ProfileScreen
import com.receiptsplitter.ui.screens.ReviewItemsScreen
import com.receiptsplitter.ui.screens.SelectProfileScreen
import com.receiptsplitter.ui.screens.SettingsScreen
import com.receiptsplitter.ui.screens.SummaryScreen
import com.receiptsplitter.ui.screens.TipCalculatorScreen
import com.receiptsplitter.ui.viewmodel.HistoryViewModel
import com.receiptsplitter.ui.viewmodel.ProfileViewModel
import com.receiptsplitter.ui.viewmodel.ReceiptViewModel
import com.receiptsplitter.ui.viewmodel.SettingsViewModel

sealed class Screen(val route: String) {
    data object Home : Screen("home")
    data object Profiles : Screen("profiles")
    data object ReviewItems : Screen("review_items")
    data object SelectProfile : Screen("select_profile")
    data object AssignItems : Screen("assign_items")
    data object TipCalculator : Screen("tip_calculator")
    data object StandaloneTipCalculator : Screen("standalone_tip_calculator")
    data object Summary : Screen("summary")
    data object History : Screen("history")
    data object PersonTotals : Screen("person_totals")
    data object Settings : Screen("settings")
    data object HistoryDetail : Screen("history_detail")
}

@Composable
fun NavGraph(
    navController: NavHostController,
    receiptViewModel: ReceiptViewModel,
    profileViewModel: ProfileViewModel,
    historyViewModel: HistoryViewModel,
    settingsViewModel: SettingsViewModel,
    isDarkMode: Boolean,
    onToggleDarkMode: () -> Unit,
    currencySymbol: String
) {
    var currentPersonNames by rememberSaveable { mutableStateOf<List<String>>(emptyList()) }
    var currentGroupName by rememberSaveable { mutableStateOf("") }
    var selectedHistoryId by rememberSaveable { mutableStateOf(-1L) }

    NavHost(
        navController = navController,
        startDestination = Screen.Home.route
    ) {
        composable(Screen.Home.route) {
            HomeScreen(
                onImageCaptured = { uri: Uri ->
                    receiptViewModel.processImage(uri)
                    navController.navigate(Screen.ReviewItems.route)
                },
                onNavigateToProfiles = {
                    navController.navigate(Screen.Profiles.route)
                },
                onNavigateToTipCalculator = {
                    navController.navigate(Screen.StandaloneTipCalculator.route)
                },
                onNavigateToHistory = {
                    navController.navigate(Screen.History.route)
                },
                onNavigateToSettings = {
                    navController.navigate(Screen.Settings.route)
                },
                onNavigateToManualEntry = {
                    receiptViewModel.resetReceipt()
                    navController.navigate(Screen.ReviewItems.route)
                },
                isDarkMode = isDarkMode,
                onToggleDarkMode = onToggleDarkMode
            )
        }

        composable(Screen.Profiles.route) {
            ProfileScreen(
                profileViewModel = profileViewModel,
                onNavigateBack = { navController.popBackStack() }
            )
        }

        composable(Screen.Settings.route) {
            SettingsScreen(
                settingsViewModel = settingsViewModel,
                onNavigateBack = { navController.popBackStack() }
            )
        }

        composable(Screen.ReviewItems.route) {
            ReviewItemsScreen(
                receiptViewModel = receiptViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToAssign = {
                    navController.navigate(Screen.SelectProfile.route)
                },
                currencySymbol = currencySymbol
            )
        }

        composable(Screen.SelectProfile.route) {
            SelectProfileScreen(
                profileViewModel = profileViewModel,
                onProfileSelected = { persons, groupName ->
                    currentPersonNames = persons
                    currentGroupName = groupName
                    navController.navigate(Screen.AssignItems.route)
                },
                onNavigateBack = { navController.popBackStack() }
            )
        }

        composable(Screen.AssignItems.route) {
            AssignItemsScreen(
                receiptViewModel = receiptViewModel,
                personNames = currentPersonNames,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToTip = {
                    navController.navigate(Screen.TipCalculator.route)
                },
                currencySymbol = currencySymbol
            )
        }

        composable(Screen.TipCalculator.route) {
            val defaultTip by settingsViewModel.defaultTipPercentage.collectAsState()
            TipCalculatorScreen(
                receiptViewModel = receiptViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToSummary = {
                    receiptViewModel.calculateSplit(currentPersonNames)
                    navController.navigate(Screen.Summary.route)
                },
                standalone = false,
                currencySymbol = currencySymbol,
                defaultTipPercentage = defaultTip
            )
        }

        composable(Screen.StandaloneTipCalculator.route) {
            val defaultTip by settingsViewModel.defaultTipPercentage.collectAsState()
            TipCalculatorScreen(
                receiptViewModel = receiptViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToSummary = { },
                standalone = true,
                currencySymbol = currencySymbol,
                defaultTipPercentage = defaultTip
            )
        }

        composable(Screen.Summary.route) {
            SummaryScreen(
                receiptViewModel = receiptViewModel,
                historyViewModel = historyViewModel,
                profileViewModel = profileViewModel,
                groupName = currentGroupName,
                personNames = currentPersonNames,
                onNavigateBack = { navController.popBackStack() },
                onNavigateHome = {
                    navController.popBackStack(Screen.Home.route, inclusive = false)
                },
                currencySymbol = currencySymbol
            )
        }

        composable(Screen.History.route) {
            HistoryScreen(
                historyViewModel = historyViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToPersonTotals = {
                    navController.navigate(Screen.PersonTotals.route)
                },
                onNavigateToDetail = { historyId ->
                    selectedHistoryId = historyId
                    navController.navigate(Screen.HistoryDetail.route)
                },
                currencySymbol = currencySymbol
            )
        }

        composable(Screen.HistoryDetail.route) {
            val history by historyViewModel.history.collectAsState()
            val entry = remember(history, selectedHistoryId) {
                history.find { it.id == selectedHistoryId }
            }
            if (entry != null) {
                HistoryDetailScreen(
                    historyEntry = entry,
                    historyViewModel = historyViewModel,
                    currencySymbol = currencySymbol,
                    onNavigateBack = { navController.popBackStack() },
                    onReSplit = { items, tax, tip ->
                        // Load items into ReceiptViewModel for re-splitting
                        receiptViewModel.resetReceipt()
                        receiptViewModel.loadItemsForReSplit(
                            items.map { histItem ->
                                ReceiptItem(
                                    id = 0,
                                    name = histItem.name,
                                    price = histItem.price,
                                    quantity = histItem.quantity
                                )
                            },
                            tax
                        )
                        navController.navigate(Screen.ReviewItems.route) {
                            popUpTo(Screen.Home.route) { inclusive = false }
                        }
                    }
                )
            }
        }

        composable(Screen.PersonTotals.route) {
            PersonTotalsScreen(
                historyViewModel = historyViewModel,
                onNavigateBack = { navController.popBackStack() },
                currencySymbol = currencySymbol
            )
        }
    }
}
