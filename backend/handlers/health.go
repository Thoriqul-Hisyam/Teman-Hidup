package handlers

import (
	"net/http"
	"time"
	"lifeos/database"
	"lifeos/models"

	"github.com/gin-gonic/gin"
)

type LogHealthInput struct {
	StartDate    *time.Time `json:"start_date"`
	EndDate      *time.Time `json:"end_date"`
	CycleLength  int        `json:"cycle_length"`
	PeriodLength int        `json:"period_length"`
	Symptoms     string     `json:"symptoms"`
	Mood         string     `json:"mood"`
	WaterIntake  int        `json:"water_intake"`
	Date         time.Time  `json:"date" binding:"required"`
}

func GetHealthRecords(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var records []models.HealthRecord
	if err := database.DB.Where("user_id = ?", userID).Order("date desc").Find(&records).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve health records"})
		return
	}

	c.JSON(http.StatusOK, records)
}

func LogHealth(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var input LogHealthInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Check if record exists for this exact day (to merge/overwrite)
	var record models.HealthRecord
	startOfDay := time.Date(input.Date.Year(), input.Date.Month(), input.Date.Day(), 0, 0, 0, 0, input.Date.Location())
	endOfDay := startOfDay.AddDate(0, 0, 1).Add(-time.Second)

	err := database.DB.Where("user_id = ? AND date BETWEEN ? AND ?", userID, startOfDay, endOfDay).First(&record).Error
	if err == nil {
		// Update existing
		if input.StartDate != nil {
			record.StartDate = input.StartDate
		}
		if input.EndDate != nil {
			record.EndDate = input.EndDate
		}
		if input.CycleLength > 0 {
			record.CycleLength = input.CycleLength
		}
		if input.PeriodLength > 0 {
			record.PeriodLength = input.PeriodLength
		}
		if input.Symptoms != "" {
			record.Symptoms = input.Symptoms
		}
		if input.Mood != "" {
			record.Mood = input.Mood
		}
		if input.WaterIntake > 0 {
			record.WaterIntake += input.WaterIntake // Accumulate water
		}
		database.DB.Save(&record)
		c.JSON(http.StatusOK, record)
		return
	}

	// Create new
	cycleLen := input.CycleLength
	if cycleLen <= 0 {
		cycleLen = 28
	}
	periodLen := input.PeriodLength
	if periodLen <= 0 {
		periodLen = 5
	}

	record = models.HealthRecord{
		UserID:       userID,
		StartDate:    input.StartDate,
		EndDate:      input.EndDate,
		CycleLength:  cycleLen,
		PeriodLength: periodLen,
		Symptoms:     input.Symptoms,
		Mood:         input.Mood,
		WaterIntake:  input.WaterIntake,
		Date:         input.Date,
	}

	if err := database.DB.Create(&record).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create health record"})
		return
	}

	c.JSON(http.StatusCreated, record)
}

func GetCyclePredictions(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var records []models.HealthRecord
	// Fetch records with starting periods
	if err := database.DB.Where("user_id = ? AND start_date IS NOT NULL", userID).Order("start_date desc").Find(&records).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to fetch cycle history"})
		return
	}

	// Defaults
	avgCycle := 28
	avgPeriod := 5
	var lastPeriodStart time.Time
	hasData := false

	if len(records) > 0 {
		hasData = true
		lastPeriodStart = *records[0].StartDate

		// Calculate averages from up to last 6 cycles
		sumCycles := 0
		sumPeriods := 0
		countCycles := 0
		countPeriods := 0

		for _, r := range records {
			if r.CycleLength > 0 {
				sumCycles += r.CycleLength
				countCycles++
			}
			if r.PeriodLength > 0 {
				sumPeriods += r.PeriodLength
				countPeriods++
			}
		}

		if countCycles > 0 {
			avgCycle = sumCycles / countCycles
		}
		if countPeriods > 0 {
			avgPeriod = sumPeriods / countPeriods
		}
	} else {
		// Default to today
		lastPeriodStart = time.Now()
	}

	nextPeriodStart := lastPeriodStart.AddDate(0, 0, avgCycle)
	nextPeriodEnd := nextPeriodStart.AddDate(0, 0, avgPeriod)

	// Ovulation is typically 14 days before next period
	ovulationDate := nextPeriodStart.AddDate(0, 0, -14)

	// Fertile window is 5 days before ovulation plus 1 day after
	fertileStart := ovulationDate.AddDate(0, 0, -5)
	fertileEnd := ovulationDate.AddDate(0, 0, 1)

	c.JSON(http.StatusOK, gin.H{
		"has_history":       hasData,
		"last_period_start": lastPeriodStart,
		"avg_cycle_length":  avgCycle,
		"avg_period_length": avgPeriod,
		"next_period_start": nextPeriodStart,
		"next_period_end":   nextPeriodEnd,
		"ovulation_date":    ovulationDate,
		"fertile_window": gin.H{
			"start": fertileStart,
			"end":   fertileEnd,
		},
	})
}

func DeleteHealthRecord(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	recordID := c.Param("id")
	var record models.HealthRecord
	if err := database.DB.Where("id = ? AND user_id = ?", recordID, userID).First(&record).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Health record not found"})
		return
	}

	if err := database.DB.Delete(&record).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete health record"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Health record deleted successfully"})
}

