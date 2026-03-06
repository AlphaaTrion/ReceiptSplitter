package com.receiptsplitter.data.db

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.receiptsplitter.data.model.SplitHistory
import kotlinx.coroutines.flow.Flow

@Dao
interface SplitHistoryDao {
    @Query("SELECT * FROM split_history ORDER BY timestamp DESC")
    fun getAllHistory(): Flow<List<SplitHistory>>

    @Query("SELECT * FROM split_history WHERE timestamp >= :startTime ORDER BY timestamp DESC")
    fun getHistorySince(startTime: Long): Flow<List<SplitHistory>>

    @Query("SELECT * FROM split_history WHERE timestamp >= :startTime AND timestamp <= :endTime ORDER BY timestamp DESC")
    fun getHistoryBetween(startTime: Long, endTime: Long): Flow<List<SplitHistory>>

    @Query("SELECT * FROM split_history WHERE groupName = :groupName ORDER BY timestamp DESC")
    fun getHistoryByGroup(groupName: String): Flow<List<SplitHistory>>

    @Query("SELECT * FROM split_history WHERE groupName = :groupName AND timestamp >= :startTime ORDER BY timestamp DESC")
    fun getHistoryByGroupSince(groupName: String, startTime: Long): Flow<List<SplitHistory>>

    @Query("SELECT DISTINCT groupName FROM split_history WHERE groupName != '' ORDER BY groupName ASC")
    fun getAllGroupNames(): Flow<List<String>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertHistory(history: SplitHistory): Long

    @Update
    suspend fun updateHistory(history: SplitHistory)

    @Query("SELECT * FROM split_history WHERE id = :id")
    suspend fun getHistoryById(id: Long): SplitHistory?

    @Delete
    suspend fun deleteHistory(history: SplitHistory)

    @Query("DELETE FROM split_history")
    suspend fun deleteAllHistory()
}
