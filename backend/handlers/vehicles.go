package handlers

import (
	"net/http"
	"time"
	"lifeos/database"
	"lifeos/models"

	"github.com/gin-gonic/gin"
)

type CreateVehicleInput struct {
	Name            string     `json:"name" binding:"required"`
	LicensePlate    string     `json:"license_plate"`
	Odometer        int        `json:"odometer"`
	LastServiceOdo  int        `json:"last_service_odo"`
	NextServiceOdo  int        `json:"next_service_odo"`
	OilChangeDueOdo int        `json:"oil_change_due_odo"`
	TaxExpiry       *time.Time `json:"tax_expiry"`
	StnkExpiry      *time.Time `json:"stnk_expiry"`
	SimExpiry       *time.Time `json:"sim_expiry"`
}

type UpdateVehicleInput struct {
	Name            *string    `json:"name"`
	LicensePlate    *string    `json:"license_plate"`
	Odometer        *int       `json:"odometer"`
	LastServiceOdo  *int       `json:"last_service_odo"`
	NextServiceOdo  *int       `json:"next_service_odo"`
	OilChangeDueOdo *int       `json:"oil_change_due_odo"`
	TaxExpiry       *time.Time `json:"tax_expiry"`
	StnkExpiry      *time.Time `json:"stnk_expiry"`
	SimExpiry       *time.Time `json:"sim_expiry"`
}

func GetVehicles(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var vehicles []models.Vehicle
	if err := database.DB.Where("user_id = ?", userID).Order("created_at desc").Find(&vehicles).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve vehicles"})
		return
	}

	c.JSON(http.StatusOK, vehicles)
}

func CreateVehicle(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	var input CreateVehicleInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	vehicle := models.Vehicle{
		UserID:          userID,
		Name:            input.Name,
		LicensePlate:    input.LicensePlate,
		Odometer:        input.Odometer,
		LastServiceOdo:  input.LastServiceOdo,
		NextServiceOdo:  input.NextServiceOdo,
		OilChangeDueOdo: input.OilChangeDueOdo,
		TaxExpiry:       input.TaxExpiry,
		StnkExpiry:      input.StnkExpiry,
		SimExpiry:       input.SimExpiry,
	}

	if err := database.DB.Create(&vehicle).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to register vehicle"})
		return
	}

	c.JSON(http.StatusCreated, vehicle)
}

func UpdateVehicle(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	vehicleID := c.Param("id")
	var vehicle models.Vehicle
	if err := database.DB.Where("id = ? AND user_id = ?", vehicleID, userID).First(&vehicle).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Vehicle not found"})
		return
	}

	var input UpdateVehicleInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if input.Name != nil {
		vehicle.Name = *input.Name
	}
	if input.LicensePlate != nil {
		vehicle.LicensePlate = *input.LicensePlate
	}
	if input.Odometer != nil {
		vehicle.Odometer = *input.Odometer
	}
	if input.LastServiceOdo != nil {
		vehicle.LastServiceOdo = *input.LastServiceOdo
	}
	if input.NextServiceOdo != nil {
		vehicle.NextServiceOdo = *input.NextServiceOdo
	}
	if input.OilChangeDueOdo != nil {
		vehicle.OilChangeDueOdo = *input.OilChangeDueOdo
	}
	if input.TaxExpiry != nil {
		vehicle.TaxExpiry = input.TaxExpiry
	}
	if input.StnkExpiry != nil {
		vehicle.StnkExpiry = input.StnkExpiry
	}
	if input.SimExpiry != nil {
		vehicle.SimExpiry = input.SimExpiry
	}

	if err := database.DB.Save(&vehicle).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update vehicle details"})
		return
	}

	c.JSON(http.StatusOK, vehicle)
}

func DeleteVehicle(c *gin.Context) {
	userID, ok := getUserID(c)
	if !ok {
		return
	}

	vehicleID := c.Param("id")
	var vehicle models.Vehicle
	if err := database.DB.Where("id = ? AND user_id = ?", vehicleID, userID).First(&vehicle).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Vehicle not found"})
		return
	}

	if err := database.DB.Delete(&vehicle).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete vehicle record"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Vehicle record deleted successfully"})
}
