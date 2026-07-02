package database

import "testing"

func TestBuildConnectionStringUsesDatabaseURL(t *testing.T) {
	t.Setenv("DATABASE_URL", "postgres://postgres:secret@db:5432/lifeos?sslmode=disable")

	if got := buildConnectionString(); got != "postgres://postgres:secret@db:5432/lifeos?sslmode=disable" {
		t.Fatalf("expected DATABASE_URL to be used, got %q", got)
	}
}

func TestBuildConnectionStringBuildsFromParts(t *testing.T) {
	t.Setenv("DB_HOST", "localhost")
	t.Setenv("DB_PORT", "5432")
	t.Setenv("DB_USER", "lifeos")
	t.Setenv("DB_PASSWORD", "secret")
	t.Setenv("DB_NAME", "lifeos")
	t.Setenv("DB_SSLMODE", "disable")

	want := "host=localhost user=lifeos password=secret dbname=lifeos port=5432 sslmode=disable"
	if got := buildConnectionString(); got != want {
		t.Fatalf("expected %q, got %q", want, got)
	}
}
