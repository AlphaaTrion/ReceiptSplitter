package com.receiptsplitter.ui.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.receiptsplitter.data.db.AppDatabase
import com.receiptsplitter.data.model.Profile
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class ProfileViewModel(application: Application) : AndroidViewModel(application) {

    private val profileDao = AppDatabase.getDatabase(application).profileDao()

    private val _profiles = MutableStateFlow<List<Profile>>(emptyList())
    val profiles: StateFlow<List<Profile>> = _profiles.asStateFlow()

    private val _selectedProfile = MutableStateFlow<Profile?>(null)
    val selectedProfile: StateFlow<Profile?> = _selectedProfile.asStateFlow()

    init {
        viewModelScope.launch {
            profileDao.getAllProfiles().collect { profileList ->
                _profiles.value = profileList
            }
        }
    }

    fun createProfile(name: String, personNames: List<String>) {
        viewModelScope.launch {
            val profile = Profile(name = name, personNames = personNames)
            profileDao.insertProfile(profile)
        }
    }

    fun updateProfile(profile: Profile) {
        viewModelScope.launch {
            profileDao.updateProfile(profile)
        }
    }

    fun deleteProfile(profile: Profile) {
        viewModelScope.launch {
            profileDao.deleteProfile(profile)
            if (_selectedProfile.value?.id == profile.id) {
                _selectedProfile.value = null
            }
        }
    }

    fun selectProfile(profile: Profile) {
        _selectedProfile.value = profile
    }

    fun clearSelection() {
        _selectedProfile.value = null
    }

    fun toggleFavorite(profile: Profile) {
        viewModelScope.launch {
            profileDao.updateProfile(profile.copy(isFavorite = !profile.isFavorite))
        }
    }
}
