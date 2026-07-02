package database

import (
	"fmt"
	"log"
	"os"

	"lifeos/models"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"
)

var DB *gorm.DB

func buildConnectionString() string {
	if databaseURL := os.Getenv("DATABASE_URL"); databaseURL != "" {
		return databaseURL
	}

	host := os.Getenv("DB_HOST")
	if host == "" {
		host = "localhost"
	}

	port := os.Getenv("DB_PORT")
	if port == "" {
		port = "5432"
	}

	user := os.Getenv("DB_USER")
	if user == "" {
		user = "postgres"
	}

	password := os.Getenv("DB_PASSWORD")
	if password == "" {
		password = "root"
	}

	dbName := os.Getenv("DB_NAME")
	if dbName == "" {
		dbName = "lifeos"
	}

	sslmode := os.Getenv("DB_SSLMODE")
	if sslmode == "" {
		sslmode = "disable"
	}

	return fmt.Sprintf("host=%s user=%s password=%s dbname=%s port=%s sslmode=%s", host, user, password, dbName, port, sslmode)
}

func InitDB() {
	var err error
	connectionString := buildConnectionString()

	log.Printf("Connecting to PostgreSQL database")
	DB, err = gorm.Open(postgres.Open(connectionString), &gorm.Config{})
	if err != nil {
		log.Fatalf("Failed to connect database: %v", err)
	}

	log.Println("Running GORM AutoMigrations...")
	err = DB.AutoMigrate(
		&models.User{},
		&models.Task{},
		&models.Reminder{},
		&models.Transaction{},
		&models.Habit{},
		&models.HabitLog{},
		&models.Note{},
		&models.Vehicle{},
		&models.HealthRecord{},
		&models.Document{},
	)
	if err != nil {
		log.Fatalf("Database auto-migration failed: %v", err)
	}
	log.Println("Database setup and migration successfully finished.")
}
