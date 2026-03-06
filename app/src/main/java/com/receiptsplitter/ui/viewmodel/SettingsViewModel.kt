package com.receiptsplitter.ui.viewmodel

import android.app.Application
import android.content.Context
import androidx.lifecycle.AndroidViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

enum class Currency(val code: String, val symbol: String, val displayName: String) {
    USD("USD", "$", "US Dollar"),
    EUR("EUR", "€", "Euro"),
    GBP("GBP", "£", "British Pound"),
    CAD("CAD", "C$", "Canadian Dollar"),
    AUD("AUD", "A$", "Australian Dollar"),
    JPY("JPY", "¥", "Japanese Yen"),
    INR("INR", "₹", "Indian Rupee"),
    MXN("MXN", "MX$", "Mexican Peso"),
    BRL("BRL", "R$", "Brazilian Real"),
    KRW("KRW", "₩", "South Korean Won"),
    QAR("QAR", "﷼", "Qatari Riyal"),
    SAR("SAR", "﷼", "Saudi Riyal"),
    AED("AED", "د.إ", "UAE Dirham"),
    BHD("BHD", "BD", "Bahraini Dinar"),
    KWD("KWD", "د.ك", "Kuwaiti Dinar"),
    OMR("OMR", "﷼", "Omani Rial"),
    EGP("EGP", "E£", "Egyptian Pound"),
    TRY("TRY", "₺", "Turkish Lira"),
    CHF("CHF", "CHF", "Swiss Franc"),
    SGD("SGD", "S$", "Singapore Dollar"),
    NZD("NZD", "NZ$", "New Zealand Dollar"),
    THB("THB", "฿", "Thai Baht"),
    PHP("PHP", "₱", "Philippine Peso"),
    PKR("PKR", "₨", "Pakistani Rupee"),
    JOD("JOD", "JD", "Jordanian Dinar")
}

class SettingsViewModel(application: Application) : AndroidViewModel(application) {

    private val prefs = application.getSharedPreferences("receipt_splitter_settings", Context.MODE_PRIVATE)

    private val _currency = MutableStateFlow(loadCurrency())
    val currency: StateFlow<Currency> = _currency.asStateFlow()

    private val _defaultTipPercentage = MutableStateFlow(loadDefaultTipPercentage())
    val defaultTipPercentage: StateFlow<Double> = _defaultTipPercentage.asStateFlow()

    private val _isDarkMode = MutableStateFlow(loadDarkMode())
    val isDarkMode: StateFlow<Boolean> = _isDarkMode.asStateFlow()

    fun setCurrency(currency: Currency) {
        _currency.value = currency
        prefs.edit().putString("currency", currency.code).apply()
    }

    fun setDefaultTipPercentage(percentage: Double) {
        _defaultTipPercentage.value = percentage
        prefs.edit().putFloat("default_tip_percentage", percentage.toFloat()).apply()
    }

    fun setDarkMode(enabled: Boolean) {
        _isDarkMode.value = enabled
        prefs.edit().putBoolean("dark_mode", enabled).apply()
    }

    fun toggleDarkMode() {
        setDarkMode(!_isDarkMode.value)
    }

    fun getCurrencySymbol(): String = _currency.value.symbol

    private fun loadCurrency(): Currency {
        val code = prefs.getString("currency", "USD") ?: "USD"
        return Currency.entries.find { it.code == code } ?: Currency.USD
    }

    private fun loadDefaultTipPercentage(): Double {
        return prefs.getFloat("default_tip_percentage", 18.0f).toDouble()
    }

    private fun loadDarkMode(): Boolean {
        return prefs.getBoolean("dark_mode", false)
    }
}
