package com.receiptsplitter.ui.navigation

import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import com.receiptsplitter.ui.screens.AssignItemsScreen
import com.receiptsplitter.ui.screens.HistoryScreen
import com.receiptsplitter.ui.screens.HomeScreen
import com.receiptsplitter.ui.screens.PersonTotalsScreen
import com.receiptsplitter.ui.screens.ProfileScreen
import com.receiptsplitter.ui.screens.ReviewItemsScreen
import com.receiptsplitter.ui.screens.SelectProfileScreen
import com.receiptsplitter.ui.screens.SummaryScreen
import com.receiptsplitter.ui.screens.TipCalculatorScreen
import com.receiptsplitter.ui.viewmodel.HistoryViewModel
import com.receiptsplitter.ui.viewmodel.ProfileViewModel
import com.receiptsplitter.ui.viewmodel.ReceiptViewModel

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
}

@Composable
fun NavGraph(
    navController: NavHostController,
    receiptViewModel: ReceiptViewModel,
    profileViewModel: ProfileViewModel,
    historyViewModel: HistoryViewModel,
    isDarkMode: Boolean,
    onToggleDarkMode: () -> Unit
) {
    var currentPersonNames by rememberSaveable { mutableStateOf<List<String>>(emptyList()) }
    var currentGroupName by rememberSaveable { mutableStateOf("") }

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

        composable(Screen.ReviewItems.route) {
            ReviewItemsScreen(
                receiptViewModel = receiptViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToAssign = {
                    navController.navigate(Screen.SelectProfile.route)
                }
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
                }
            )
        }

        composable(Screen.TipCalculator.route) {
            TipCalculatorScreen(
                receiptViewModel = receiptViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToSummary = {
                    receiptViewModel.calculateSplit(currentPersonNames)
                    navController.navigate(Screen.Summary.route)
                },
                standalone = false
            )
        }

        composable(Screen.StandaloneTipCalculator.route) {
            TipCalculatorScreen(
                receiptViewModel = receiptViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToSummary = { },
                standalone = true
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
                }
            )
        }

        composable(Screen.History.route) {
            HistoryScreen(
                historyViewModel = historyViewModel,
                onNavigateBack = { navController.popBackStack() },
                onNavigateToPersonTotals = {
                    navController.navigate(Screen.PersonTotals.route)
                }
            )
        }

        composable(Screen.PersonTotals.route) {
            PersonTotalsScreen(
                historyViewModel = historyViewModel,
                onNavigateBack = { navController.popBackStack() }
            )
        }
    }
}
