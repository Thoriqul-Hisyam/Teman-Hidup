package handlers

import (
	"net/http"
	"time"
	"lifeos/database"
	"lifeos/models"

	"github.com/gin-gonic/gin"
)

type CreateReminderInput struct {
	Title        string    `json:"title" binding:"required"`
	Message      string    `json:"message"`
	Type         string    `json:"type"` // once, daily, weekly, monthly, yearly
	TriggerTime  time.Time `json:"trigger_time" binding:"required"`
	IntervalDays int       `json:"interval_days"`
}

type UpdateReminderInput struct {
	Title        *string    `json:"title"`
	Message      *string    `json:"message"`
	Type         *string    `json:"type"`
	TriggerTime  *time.Time `json:"trigger_time"`
	IntervalDays *int       `json:"interval_days"`
	IsActive     *bool      `json:"is_active"`
	SnoozeCount  *int       `json:"snooze_count"`
}

func GetReminders(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var reminders []models.Reminder
	if err := database.DB.Where("user_id = ?", userID).Order("trigger_time asc").Find(&reminders).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve reminders"})
		return
	}

	c.JSON(http.StatusOK, reminders)
}

func CreateReminder(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var input CreateReminderInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	rType := input.Type
	if rType == "" {
		rType = "once"
	}

	reminder := models.Reminder{
		UserID:       userID,
		Title:        input.Title,
		Message:      input.Message,
		Type:         rType,
		TriggerTime:  input.TriggerTime,
		IntervalDays: input.IntervalDays,
		IsActive:     true,
		SnoozeCount:  0,
	}

	if err := database.DB.Create(&reminder).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create reminder"})
		return
	}

	c.JSON(http.StatusCreated, reminder)
}

func UpdateReminder(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	reminderID := c.Param("id")
	var reminder models.Reminder
	if err := database.DB.Where("id = ? AND user_id = ?", reminderID, userID).First(&reminder).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Reminder not found"})
		return
	}

	var input UpdateReminderInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if input.Title != nil {
		reminder.Title = *input.Title
	}
	if input.Message != nil {
		reminder.Message = *input.Message
	}
	if input.Type != nil {
		reminder.Type = *input.Type
	}
	if input.TriggerTime != nil {
		reminder.TriggerTime = *input.TriggerTime
	}
	if input.IntervalDays != nil {
		reminder.IntervalDays = *input.IntervalDays
	}
	if input.IsActive != nil {
		reminder.IsActive = *input.IsActive
	}
	if input.SnoozeCount != nil {
		reminder.SnoozeCount = *input.SnoozeCount
	}

	if err := database.DB.Save(&reminder).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update reminder"})
		return
	}

	c.JSON(http.StatusOK, reminder)
}

func DeleteReminder(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	reminderID := c.Param("id")
	var reminder models.Reminder
	if err := database.DB.Where("id = ? AND user_id = ?", reminderID, userID).First(&reminder).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Reminder not found"})
		return
	}

	if err := database.DB.Delete(&reminder).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete reminder"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Reminder deleted successfully"})
}
