package main

import (
	"log"
	"net/http"
	"os"
	"time"

	"lifeos/database"
	"lifeos/handlers"
	"lifeos/middleware"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
)

func main() {
	// Set Gin mode
	ginMode := os.Getenv("GIN_MODE")
	if ginMode == "" {
		ginMode = gin.DebugMode
	}
	gin.SetMode(ginMode)

	// Initialize DB
	database.InitDB()

	// Initialize Router
	router := gin.Default()

	// Configure CORS
	router.Use(cors.New(cors.Config{
		AllowOrigins:     []string{"*"},
		AllowMethods:     []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowHeaders:     []string{"Origin", "Content-Type", "Accept", "Authorization"},
		ExposeHeaders:    []string{"Content-Length"},
		AllowCredentials: true,
		MaxAge:           12 * time.Hour,
	}))

	// Serve uploaded files statically
	router.Static("/uploads", "./uploads")

	// Global Health Check
	router.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok", "time": time.Now().Format(time.RFC3339)})
	})

	// API Group
	api := router.Group("/api")
	{
		// Auth routes (Public)
		auth := api.Group("/auth")
		{
			auth.POST("/register", handlers.Register)
			auth.POST("/login", handlers.Login)
		}

		// Protected routes
		protected := api.Group("")
		protected.Use(middleware.AuthMiddleware())
		{
			// User Profile
			protected.GET("/auth/profile", handlers.Profile)

			// Tasks (To-Do)
			protected.GET("/tasks", handlers.GetTasks)
			protected.POST("/tasks", handlers.CreateTask)
			protected.PUT("/tasks/:id", handlers.UpdateTask)
			protected.DELETE("/tasks/:id", handlers.DeleteTask)

			// Notes
			protected.GET("/notes", handlers.GetNotes)
			protected.POST("/notes", handlers.CreateNote)
			protected.PUT("/notes/:id", handlers.UpdateNote)
			protected.DELETE("/notes/:id", handlers.DeleteNote)

			// Budget Tracker
			protected.GET("/budget/transactions", handlers.GetTransactions)
			protected.POST("/budget/transactions", handlers.CreateTransaction)
			protected.DELETE("/budget/transactions/:id", handlers.DeleteTransaction)
			protected.GET("/budget/summary", handlers.GetBudgetSummary)

			// Habit Tracker
			protected.GET("/habits", handlers.GetHabits)
			protected.POST("/habits", handlers.CreateHabit)
			protected.DELETE("/habits/:id", handlers.DeleteHabit)
			protected.POST("/habits/:id/log", handlers.LogHabit)
			protected.DELETE("/habits/:id/log", handlers.UnlogHabit)

			// Reminders
			protected.GET("/reminders", handlers.GetReminders)
			protected.POST("/reminders", handlers.CreateReminder)
			protected.PUT("/reminders/:id", handlers.UpdateReminder)
			protected.DELETE("/reminders/:id", handlers.DeleteReminder)

			// Vehicle Manager
			protected.GET("/vehicles", handlers.GetVehicles)
			protected.POST("/vehicles", handlers.CreateVehicle)
			protected.PUT("/vehicles/:id", handlers.UpdateVehicle)
			protected.DELETE("/vehicles/:id", handlers.DeleteVehicle)

			// Women's Health
			protected.GET("/health", handlers.GetHealthRecords)
			protected.POST("/health", handlers.LogHealth)
			protected.GET("/health/prediction", handlers.GetCyclePredictions)
			protected.DELETE("/health/:id", handlers.DeleteHealthRecord)

			// Document Vault
			protected.GET("/vault", handlers.GetDocuments)
			protected.POST("/vault", handlers.CreateDocument)
			protected.DELETE("/vault/:id", handlers.DeleteDocument)
		}
	}

	// Port setup
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	log.Printf("Starting LifeOS server on port %s...", port)
	if err := router.Run(":" + port); err != nil {
		log.Fatalf("Server startup failed: %v", err)
	}
}
