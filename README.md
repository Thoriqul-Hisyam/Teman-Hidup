# LifeOS - Personal Life Management Platform

A comprehensive personal life management application built with **Go** (backend) and **Flutter** (mobile).

## Architecture

```
lifeos/
├── backend/          # Go REST API (Gin + GORM + SQLite)
│   ├── main.go       # Entry point & route definitions
│   ├── database/     # DB connection & auto-migrations
│   ├── models/       # GORM data models
│   ├── middleware/    # JWT authentication
│   └── handlers/     # REST endpoint controllers
└── mobile/           # Flutter Mobile App
    ├── pubspec.yaml   # Dependencies
    └── lib/
        ├── main.dart       # App bootstrap & provider setup
        ├── core/           # API client & theme system
        ├── models/         # Dart data models
        ├── providers/      # ChangeNotifier state management
        └── screens/        # UI screens (11 screens)
```

## Features

| Module           | Description                                      |
|------------------|--------------------------------------------------|
| Dashboard        | Life Score, daily summaries, module launchpad     |
| To-Do List       | Tasks with priority, due dates, categories       |
| Notes            | Rich notes with pinning, archiving, color coding |
| Budget Tracker   | Income/expense logging, category breakdown       |
| Habit Tracker    | Daily check-ins, streak tracking, weekly grid    |
| Calendar         | Monthly grid view with task indicators           |
| Reminders        | One-time & recurring reminder scheduling         |
| Vehicle Manager  | Service logs, document expiry alerts             |
| Women's Health   | Cycle tracking, ovulation prediction, moods      |
| Document Vault   | KTP, SIM, STNK, Passport secure storage         |
| AI Assistant     | Natural language command parser chatbot           |

## Getting Started

### Backend (Go)

**Prerequisites:** Go 1.25+ installed, GCC compiler (for CGo/SQLite)

```bash
cd backend

# Download dependencies (already done via go mod tidy)
go mod tidy

# Run the server
go run main.go

# Or build and run the binary
go build -o lifeos.exe .
./lifeos.exe
```

The server starts on `http://localhost:8080`.  
Health check: `GET http://localhost:8080/health`

**Environment Variables (optional):**
| Variable     | Default                             | Description           |
|--------------|-------------------------------------|-----------------------|
| `PORT`       | `8080`                              | Server port           |
| `DB_NAME`    | `lifeos.db`                         | SQLite database file  |
| `JWT_SECRET` | `lifeos_jwt_secret_key_change_me..` | JWT signing key       |
| `GIN_MODE`   | `debug`                             | `debug` or `release`  |

### Mobile (Flutter)

**Prerequisites:** Flutter SDK 3.0+, Android Studio or VS Code with Flutter extension

```bash
cd mobile

# Initialize Flutter project scaffold (one-time)
flutter create --org com.lifeos .

# Install dependencies
flutter pub get

# Run on connected device or emulator
flutter run
```

> **Note:** Update `baseUrl` in `lib/core/api_client.dart`:
> - Android Emulator: `http://10.0.2.2:8080/api`
> - iOS Simulator / Physical device: `http://<your-local-ip>:8080/api`

**Offline Mode:** The app includes mock data seeds and offline fallbacks. Use these credentials for offline demo:
- Email: `user@lifeos.com`
- Password: `password`

## API Endpoints

### Public
| Method | Endpoint              | Description     |
|--------|-----------------------|-----------------|
| POST   | `/api/auth/register`  | Create account  |
| POST   | `/api/auth/login`     | Login & get JWT |

### Protected (Bearer Token required)
| Method | Endpoint                      | Description               |
|--------|-------------------------------|---------------------------|
| GET    | `/api/auth/profile`           | Get user profile          |
| GET    | `/api/tasks`                  | List tasks                |
| POST   | `/api/tasks`                  | Create task               |
| PUT    | `/api/tasks/:id`              | Update task               |
| DELETE | `/api/tasks/:id`              | Delete task               |
| GET    | `/api/notes`                  | List notes                |
| POST   | `/api/notes`                  | Create note               |
| PUT    | `/api/notes/:id`              | Update note               |
| DELETE | `/api/notes/:id`              | Delete note               |
| GET    | `/api/budget/transactions`    | List transactions         |
| POST   | `/api/budget/transactions`    | Log transaction           |
| DELETE | `/api/budget/transactions/:id`| Delete transaction        |
| GET    | `/api/budget/summary`         | Budget stats breakdown    |
| GET    | `/api/habits`                 | List habits               |
| POST   | `/api/habits`                 | Create habit              |
| DELETE | `/api/habits/:id`             | Delete habit              |
| POST   | `/api/habits/:id/log`         | Log habit completion      |
| DELETE | `/api/habits/:id/log`         | Remove habit log          |
| GET    | `/api/reminders`              | List reminders            |
| POST   | `/api/reminders`              | Create reminder           |
| PUT    | `/api/reminders/:id`          | Update reminder           |
| DELETE | `/api/reminders/:id`          | Delete reminder           |
| GET    | `/api/vehicles`               | List vehicles             |
| POST   | `/api/vehicles`               | Add vehicle               |
| PUT    | `/api/vehicles/:id`           | Update vehicle            |
| DELETE | `/api/vehicles/:id`           | Delete vehicle            |
| GET    | `/api/health`                 | List health records       |
| POST   | `/api/health`                 | Log health entry          |
| GET    | `/api/health/prediction`      | Cycle predictions         |
| GET    | `/api/vault`                  | List documents            |
| POST   | `/api/vault`                  | Upload document           |
| DELETE | `/api/vault/:id`              | Delete document           |

## License

Private — LifeOS Startup Project
