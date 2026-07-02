package models

import (
	"time"
)

type User struct {
	ID        uint      `gorm:"primaryKey" json:"id"`
	Name      string    `gorm:"size:255;not null" json:"name"`
	Email     string    `gorm:"size:255;uniqueIndex;not null" json:"email"`
	Password  string    `gorm:"size:255;not null" json:"-"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`

	Tasks        []Task         `json:"-"`
	Reminders    []Reminder     `json:"-"`
	Transactions []Transaction  `json:"-"`
	Habits       []Habit        `json:"-"`
	Notes        []Note         `json:"-"`
	Vehicles     []Vehicle      `json:"-"`
	Healths      []HealthRecord `json:"-"`
	Documents    []Document     `json:"-"`
}

type Task struct {
	ID          uint       `gorm:"primaryKey" json:"id"`
	UserID      uint       `gorm:"not null" json:"user_id"`
	Title       string     `gorm:"size:255;not null" json:"title"`
	Description string     `gorm:"type:text" json:"description"`
	Priority    string     `gorm:"size:50;default:'medium'" json:"priority"` // low, medium, high
	DueDate     *time.Time `json:"due_date"`
	Category    string     `gorm:"size:100;default:'inbox'" json:"category"`
	IsCompleted bool       `gorm:"default:false" json:"is_completed"`
	CompletedAt *time.Time `json:"completed_at"`
	CreatedAt   time.Time  `json:"created_at"`
	UpdatedAt   time.Time  `json:"updated_at"`
}

type Reminder struct {
	ID           uint      `gorm:"primaryKey" json:"id"`
	UserID       uint      `gorm:"not null" json:"user_id"`
	Title        string    `gorm:"size:255;not null" json:"title"`
	Message      string    `gorm:"type:text" json:"message"`
	Type         string    `gorm:"size:50;default:'once'" json:"type"` // once, daily, weekly, monthly, yearly
	TriggerTime  time.Time `json:"trigger_time"`
	IntervalDays int       `gorm:"default:0" json:"interval_days"`
	IsActive     bool      `gorm:"default:true" json:"is_active"`
	SnoozeCount  int       `gorm:"default:0" json:"snooze_count"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

type Transaction struct {
	ID        uint      `gorm:"primaryKey" json:"id"`
	UserID    uint      `gorm:"not null" json:"user_id"`
	Type      string    `gorm:"size:50;not null" json:"type"` // income, expense, transfer
	Amount    float64   `gorm:"not null" json:"amount"`
	Category  string    `gorm:"size:100;default:'general'" json:"category"`
	Notes     string    `gorm:"type:text" json:"notes"`
	Date      time.Time `json:"date"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type Habit struct {
	ID         uint       `gorm:"primaryKey" json:"id"`
	UserID     uint       `gorm:"not null" json:"user_id"`
	Name       string     `gorm:"size:255;not null" json:"name"`
	Frequency  string     `gorm:"size:50;default:'daily'" json:"frequency"` // daily, weekly
	Streak     int        `gorm:"default:0" json:"streak"`
	BestStreak int        `gorm:"default:0" json:"best_streak"`
	CreatedAt  time.Time  `json:"created_at"`
	UpdatedAt  time.Time  `json:"updated_at"`
	Logs       []HabitLog `gorm:"constraint:OnDelete:CASCADE;" json:"logs,omitempty"`
}

type HabitLog struct {
	ID        uint      `gorm:"primaryKey" json:"id"`
	HabitID   uint      `gorm:"not null" json:"habit_id"`
	Date      string    `gorm:"size:50;not null" json:"date"` // YYYY-MM-DD
	CreatedAt time.Time `json:"created_at"`
}

type Note struct {
	ID         uint      `gorm:"primaryKey" json:"id"`
	UserID     uint      `gorm:"not null" json:"user_id"`
	Title      string    `gorm:"size:255;default:''" json:"title"`
	Content    string    `gorm:"type:text" json:"content"`
	IsPinned   bool      `gorm:"default:false" json:"is_pinned"`
	IsArchived bool      `gorm:"default:false" json:"is_archived"`
	Color      string    `gorm:"size:50;default:'#ffffff'" json:"color"`
	CreatedAt  time.Time `json:"created_at"`
	UpdatedAt  time.Time `json:"updated_at"`
}

type Vehicle struct {
	ID              uint       `gorm:"primaryKey" json:"id"`
	UserID          uint       `gorm:"not null" json:"user_id"`
	Name            string     `gorm:"size:255;not null" json:"name"`
	LicensePlate    string     `gorm:"size:50" json:"license_plate"`
	Odometer        int        `gorm:"default:0" json:"odometer"`
	LastServiceOdo  int        `gorm:"default:0" json:"last_service_odo"`
	NextServiceOdo  int        `gorm:"default:0" json:"next_service_odo"`
	OilChangeDueOdo int        `gorm:"default:0" json:"oil_change_due_odo"`
	TaxExpiry       *time.Time `json:"tax_expiry"`
	StnkExpiry      *time.Time `json:"stnk_expiry"`
	SimExpiry       *time.Time `json:"sim_expiry"`
	CreatedAt       time.Time  `json:"created_at"`
	UpdatedAt       time.Time  `json:"updated_at"`
}

type HealthRecord struct {
	ID           uint       `gorm:"primaryKey" json:"id"`
	UserID       uint       `gorm:"not null" json:"user_id"`
	StartDate    *time.Time `json:"start_date"` // Period start
	EndDate      *time.Time `json:"end_date"`   // Period end
	CycleLength  int        `gorm:"default:28" json:"cycle_length"`
	PeriodLength int        `gorm:"default:5" json:"period_length"`
	Symptoms     string     `gorm:"type:text" json:"symptoms"`    // Comma-separated list
	Mood         string     `gorm:"size:100" json:"mood"`
	WaterIntake  int        `gorm:"default:0" json:"water_intake"` // In ml
	Date         time.Time  `gorm:"index" json:"date"`
	CreatedAt    time.Time  `json:"created_at"`
	UpdatedAt    time.Time  `json:"updated_at"`
}

type Document struct {
	ID          uint       `gorm:"primaryKey" json:"id"`
	UserID      uint       `gorm:"not null" json:"user_id"`
	Type        string     `gorm:"size:50;not null" json:"type"` // KTP, SIM, STNK, Passport, BPJS, NPWP
	Title       string     `gorm:"size:255;not null" json:"title"`
	DocNumber   string     `gorm:"size:255" json:"doc_number"`
	ExpiryDate  *time.Time `json:"expiry_date"`
	FilePath    string     `gorm:"size:255" json:"file_path"`
	IsEncrypted bool       `gorm:"default:false" json:"is_encrypted"`
	CreatedAt   time.Time  `json:"created_at"`
	UpdatedAt   time.Time  `json:"updated_at"`
}
