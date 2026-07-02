package handlers

import (
	"net/http"
	"time"
	"lifeos/database"
	"lifeos/models"

	"github.com/gin-gonic/gin"
)

type CreateTransactionInput struct {
	Type     string    `json:"type" binding:"required"` // income, expense, transfer
	Amount   float64   `json:"amount" binding:"required"`
	Category string    `json:"category"`
	Notes    string    `json:"notes"`
	Date     time.Time `json:"date" binding:"required"`
}

func GetTransactions(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var transactions []models.Transaction
	if err := database.DB.Where("user_id = ?", userID).Order("date desc, created_at desc").Find(&transactions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve transactions"})
		return
	}

	c.JSON(http.StatusOK, transactions)
}

func CreateTransaction(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var input CreateTransactionInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	category := input.Category
	if category == "" {
		category = "general"
	}

	tx := models.Transaction{
		UserID:   userID,
		Type:     input.Type,
		Amount:   input.Amount,
		Category: category,
		Notes:    input.Notes,
		Date:     input.Date,
	}

	if err := database.DB.Create(&tx).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to log transaction"})
		return
	}

	c.JSON(http.StatusCreated, tx)
}

func DeleteTransaction(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	txID := c.Param("id")
	var tx models.Transaction
	if err := database.DB.Where("id = ? AND user_id = ?", txID, userID).First(&tx).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Transaction not found"})
		return
	}

	if err := database.DB.Delete(&tx).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete transaction"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Transaction deleted successfully"})
}

func GetBudgetSummary(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var transactions []models.Transaction
	if err := database.DB.Where("user_id = ?", userID).Find(&transactions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to compile budget statistics"})
		return
	}

	totalIncome := 0.0
	totalExpense := 0.0
	categoryBreakdown := make(map[string]float64)

	for _, tx := range transactions {
		if tx.Type == "income" {
			totalIncome += tx.Amount
		} else if tx.Type == "expense" {
			totalExpense += tx.Amount
			categoryBreakdown[tx.Category] += tx.Amount
		}
	}

	c.JSON(http.StatusOK, gin.H{
		"total_income":       totalIncome,
		"total_expense":      totalExpense,
		"net_balance":        totalIncome - totalExpense,
		"category_breakdown": categoryBreakdown,
	})
}
