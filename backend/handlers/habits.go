package handlers

import (
	"net/http"
	"sort"
	"time"
	"lifeos/database"
	"lifeos/models"

	"github.com/gin-gonic/gin"
)

type CreateHabitInput struct {
	Name      string `json:"name" binding:"required"`
	Frequency string `json:"frequency"` // daily, weekly
}

type LogHabitInput struct {
	Date string `json:"date" binding:"required"` // YYYY-MM-DD
}

func GetHabits(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var habits []models.Habit
	if err := database.DB.Preload("Logs").Where("user_id = ?", userID).Order("created_at desc").Find(&habits).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve habits"})
		return
	}

	c.JSON(http.StatusOK, habits)
}

func CreateHabit(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var input CreateHabitInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	freq := input.Frequency
	if freq == "" {
		freq = "daily"
	}

	habit := models.Habit{
		UserID:     userID,
		Name:       input.Name,
		Frequency:  freq,
		Streak:     0,
		BestStreak: 0,
	}

	if err := database.DB.Create(&habit).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create habit"})
		return
	}

	c.JSON(http.StatusCreated, habit)
}

func LogHabit(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	habitID := c.Param("id")
	var habit models.Habit
	if err := database.DB.Where("id = ? AND user_id = ?", habitID, userID).First(&habit).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Habit not found"})
		return
	}

	var input LogHabitInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Check if already logged on this date
	var existingLog models.HabitLog
	err := database.DB.Where("habit_id = ? AND date = ?", habit.ID, input.Date).First(&existingLog).Error
	if err == nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Habit already completed on this date"})
		return
	}

	log := models.HabitLog{
		HabitID: habit.ID,
		Date:    input.Date,
	}

	if err := database.DB.Create(&log).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to log completion"})
		return
	}

	// Recompute streaks
	recomputeHabitStreaks(&habit)

	// Preload Logs for the response
	database.DB.Preload("Logs").First(&habit, habit.ID)

	c.JSON(http.StatusOK, habit)
}

func UnlogHabit(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	habitID := c.Param("id")
	date := c.Query("date") // YYYY-MM-DD
	if date == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Date query parameter is required"})
		return
	}

	var habit models.Habit
	if err := database.DB.Where("id = ? AND user_id = ?", habitID, userID).First(&habit).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Habit not found"})
		return
	}

	var log models.HabitLog
	if err := database.DB.Where("habit_id = ? AND date = ?", habit.ID, date).First(&log).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Log not found for date"})
		return
	}

	if err := database.DB.Delete(&log).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to remove log"})
		return
	}

	// Recompute streaks
	recomputeHabitStreaks(&habit)

	// Preload Logs for the response
	database.DB.Preload("Logs").First(&habit, habit.ID)

	c.JSON(http.StatusOK, habit)
}

func DeleteHabit(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	habitID := c.Param("id")
	var habit models.Habit
	if err := database.DB.Where("id = ? AND user_id = ?", habitID, userID).First(&habit).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Habit not found"})
		return
	}

	if err := database.DB.Delete(&habit).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete habit"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Habit deleted successfully"})
}

// Helper to recompute habit streaks based on logs
func recomputeHabitStreaks(habit *models.Habit) {
	var logs []models.HabitLog
	database.DB.Where("habit_id = ?", habit.ID).Find(&logs)

	if len(logs) == 0 {
		habit.Streak = 0
		database.DB.Save(habit)
		return
	}

	// Gather unique dates and sort them
	dateMap := make(map[string]bool)
	var dates []string
	for _, l := range logs {
		if !dateMap[l.Date] {
			dateMap[l.Date] = true
			dates = append(dates, l.Date)
		}
	}
	sort.Strings(dates)

	// Calculate streaks
	// We parse dates as YYYY-MM-DD
	const layout = "2006-01-02"
	var parsedDates []time.Time
	for _, d := range dates {
		t, err := time.Parse(layout, d)
		if err == nil {
			parsedDates = append(parsedDates, t)
		}
	}

	if len(parsedDates) == 0 {
		return
	}

	// Longest consecutive run
	maxStreak := 0
	currentRun := 0
	var prev time.Time

	for i, d := range parsedDates {
		if i == 0 {
			currentRun = 1
		} else {
			diff := d.Sub(prev).Hours()
			if diff <= 28 { // roughly 1 day (handling DST, etc.)
				currentRun++
			} else if diff > 28 {
				if currentRun > maxStreak {
					maxStreak = currentRun
				}
				currentRun = 1
			}
		}
		prev = d
	}
	if currentRun > maxStreak {
		maxStreak = currentRun
	}

	// Current active streak (ending today or yesterday)
	todayStr := time.Now().Format(layout)
	yesterdayStr := time.Now().AddDate(0, 0, -1).Format(layout)

	activeStreak := 0
	if dateMap[todayStr] || dateMap[yesterdayStr] {
		// Walk backward from latest log
		activeRun := 0
		checkDate := time.Now()
		if !dateMap[todayStr] && dateMap[yesterdayStr] {
			checkDate = time.Now().AddDate(0, 0, -1)
		}

		for {
			dateStr := checkDate.Format(layout)
			if dateMap[dateStr] {
				activeRun++
				checkDate = checkDate.AddDate(0, 0, -1)
			} else {
				break
			}
		}
		activeStreak = activeRun
	}

	habit.Streak = activeStreak
	if maxStreak > habit.BestStreak {
		habit.BestStreak = maxStreak
	}
	if habit.Streak > habit.BestStreak {
		habit.BestStreak = habit.Streak
	}

	database.DB.Save(habit)
}
