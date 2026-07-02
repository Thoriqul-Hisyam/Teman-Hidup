package handlers

import (
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"time"
	"lifeos/database"
	"lifeos/models"

	"github.com/gin-gonic/gin"
)

type CreateDocumentInput struct {
	Type        string     `form:"type" binding:"required"`
	Title       string     `form:"title" binding:"required"`
	DocNumber   string     `form:"doc_number"`
	ExpiryDate  *time.Time `form:"expiry_date"`
	IsEncrypted bool       `form:"is_encrypted"`
}

func GetDocuments(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var docs []models.Document
	if err := database.DB.Where("user_id = ?", userID).Order("created_at desc").Find(&docs).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve documents"})
		return
	}

	c.JSON(http.StatusOK, docs)
}

func CreateDocument(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	// Read fields
	var input CreateDocumentInput
	if err := c.ShouldBind(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Handle file upload
	file, err := c.FormFile("file")
	filePath := ""
	if err == nil {
		// Create uploads folder if not exists
		uploadDir := "./uploads"
		if err := os.MkdirAll(uploadDir, 0755); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create uploads directory"})
			return
		}

		// Ensure unique filename
		filename := fmt.Sprintf("%d_%d_%s", userID, time.Now().UnixNano(), filepath.Base(file.Filename))
		filePath = filepath.Join(uploadDir, filename)

		if err := c.SaveUploadedFile(file, filePath); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to save file"})
			return
		}
	}

	doc := models.Document{
		UserID:      userID,
		Type:        input.Type,
		Title:       input.Title,
		DocNumber:   input.DocNumber,
		ExpiryDate:  input.ExpiryDate,
		FilePath:    filePath,
		IsEncrypted: input.IsEncrypted,
	}

	if err := database.DB.Create(&doc).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to save document meta"})
		return
	}

	c.JSON(http.StatusCreated, doc)
}

func DeleteDocument(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	docID := c.Param("id")
	var doc models.Document
	if err := database.DB.Where("id = ? AND user_id = ?", docID, userID).First(&doc).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Document not found"})
		return
	}

	// Delete file from disk if it exists
	if doc.FilePath != "" {
		_ = os.Remove(doc.FilePath)
	}

	if err := database.DB.Delete(&doc).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete document"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Document deleted successfully"})
}
