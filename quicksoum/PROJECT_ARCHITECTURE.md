# 🏗️ QuickSoum Project Architecture & File Interactions

## 📋 **Project Structure Overview**

```
lib/
├── main.dart                            # 🚀 App Entry Point & Multi-Provider Setup
├── models/
│   ├── user.dart                       # 📊 User Data Model
│   ├── client.dart                     # 👥 Client Data Model
│   └── facture.dart                    # 🧾 Invoice Data Model
├── screens/
│   ├── login_screen.dart               # 🔐 Authentication UI
│   ├── register_screen.dart            # 📝 Registration UI
│   ├── reset_password_screen.dart      # 🔄 Password Reset UI
│   ├── homepage.dart                   # 🏠 Main Dashboard with Navigation
│   ├── profile_screen.dart             # 👤 User Profile Management
│   ├── devis_screen.dart               # 📋 Quote Creation & Management
│   ├── historique_devis_screen.dart    # 📚 Quote History & Status Management
│   ├── client_screen.dart              # 👥 Client Management with Search
│   ├── facture_screen.dart             # 🧾 Invoice Management
│   ├── facture_viewer_scren.dart       # 👁️ Invoice PDF Viewer
│   ├── pdf_viewer_screen.dart          # 📄 PDF Generation & Viewer
│   └── rapport_screen.dart             # 📊 Reports & Analytics
├── services/
│   ├── database_auth_service.dart      # 🔑 Authentication Logic
│   ├── database_helper.dart            # 🗄️ Database Operations (SQLite)
│   ├── image_service.dart              # 🖼️ Image Upload to Cloudinary
│   ├── devis_service.dart              # 📊 Quote Business Logic with Provider
│   ├── factures_service.dart           # 🧾 Invoice Business Logic with Provider
│   ├── client_service.dart             # 👥 Client Management Logic
│   └── email_service.dart              # 📧 Email Integration
└── utils/
    ├── app_config.dart                 # ⚙️ Configuration Settings
    └── cloudinary_test.dart            # 🧪 Cloudinary Testing Utilities
```

---

## 🔗 **File Interaction Flow**

### **1. Application Bootstrap (main.dart)**

```dart
main.dart
    ↓
📋 Initializes Flutter framework
📋 Calls DatabaseAuthService.initializeDatabase()
📋 Sets up Material Design 3 theme with QuickSoum branding
📋 Multi-Provider setup for state management
📋 Creates AuthWrapper for authentication state management
    ↓
MultiProvider(DevisService, FacturesService) → MaterialApp → AuthWrapper → Route Decision
```

**Key Responsibilities:**
- App initialization and configuration
- Database setup on startup  
- Multi-provider state management setup
- Theme configuration (Material Design 3 with gold/black branding)
- Authentication state management routing

---

### **2. Data Layer Architecture**

#### **🗄️ Database Helper (database_helper.dart)**
```dart
DatabaseHelper
    ↓
📋 SQLite database initialization
📋 Table creation and schema management
📋 CRUD operations for all entities
📋 Cross-platform compatibility (Web/Mobile)
    ↓
Tables: users, clients, articles, devis, devis_articles, images
```

**Database Schema:**
- **users**: User account information with logo/signature URLs
- **clients**: Customer data with contact info and discounts
- **articles**: Product/service catalog
- **devis**: Quote headers with status tracking and automatic expiration
- **devis_articles**: Quote line items with pricing
- **factures**: Invoice data with due dates and payment tracking
- **facture_articles**: Invoice line items
- **images**: File metadata and Cloudinary URLs

---

### **3. Authentication System**

#### **🔑 Authentication Service (database_auth_service.dart)**
```dart
DatabaseAuthService
    ↓
📋 User registration with image upload
📋 Login with password hashing (SHA-256)
📋 Authentication state management
📋 Cross-platform image handling
    ↓
Uses: DatabaseHelper + ImageService
```

**Authentication Flow:**
1. **Registration**: User data → Password hashing → Image upload → Database storage
2. **Login**: Credentials → Hash verification → User session creation
3. **State Management**: Stream-based authentication state broadcasting

---

### **4. Image Management**

#### **🖼️ Image Service (image_service.dart)**
```dart
ImageService
    ↓
📋 Cloudinary integration
📋 Image upload with progress tracking
📋 Image optimization and transformation
📋 URL generation for stored images
    ↓
Returns: CloudinaryResponse with secure URLs
```

**Image Flow:**
1. **File Selection**: User picks logo/signature
2. **Upload**: File → Cloudinary → Secure URL
3. **Storage**: URL saved in database
4. **Display**: URL retrieved for UI rendering

---

### **5. Business Logic Services**

#### **📊 Devis Service (devis_service.dart)**
```dart
DevisService (ChangeNotifier)
    ↓
📋 Quote creation workflow with step-by-step wizard
📋 Client selection and validation
📋 Article management with pricing calculations
📋 Automatic quote expiration handling
📋 PDF generation and database persistence
    ↓
Uses: DatabaseHelper + Provider pattern for state management
```

#### **🧾 Factures Service (factures_service.dart)**  
```dart
FacturesService (ChangeNotifier)
    ↓
📋 Invoice creation from approved quotes
📋 Custom due date selection
📋 Invoice status management
📋 Payment tracking and reporting
📋 PDF generation for invoices
    ↓
Uses: DatabaseHelper + Facture model + DevisService integration
```

#### **👥 Client Service (client_service.dart)**
```dart
ClientService
    ↓
📋 Client CRUD operations
📋 Search and filtering capabilities
📋 Contact information management
📋 Discount/remise management
    ↓
Uses: DatabaseHelper + Client model
```

---

### **6. User Interface Layer**

#### **🔐 Login Screen (login_screen.dart)**
```dart
LoginScreen
    ↓
📋 User credential input
📋 Form validation
📋 Calls DatabaseAuthService.login()
📋 Navigation to HomePage on success
    ↓
Uses: DatabaseAuthService
```

#### **📝 Register Screen (register_screen.dart)**
```dart
RegisterScreen
    ↓
📋 Multi-field registration form
📋 Image picker integration (logo/signature)
📋 Cross-platform file handling
📋 Form validation and submission
    ↓
Uses: DatabaseAuthService + ImagePicker
```

#### **🏠 Homepage (homepage.dart)**
```dart
HomePage
    ↓
📋 Main application dashboard with animated UI
📋 Real-time statistics from database
📋 Quick action cards for navigation
📋 Recent quotes display
📋 Drawer navigation with all app sections
📋 User profile integration
    ↓
Uses: DevisService (Provider) + DatabaseAuthService + Navigation
```

#### **📋 Devis Management**
```dart
DevisScreen
    ↓
📋 Multi-step quote creation wizard
📋 Client selection with search
📋 Article management with dynamic pricing
📋 Settings configuration (TVA, validity dates)
📋 Review and PDF generation
    ↓
HistoriqueDevisScreen
    ↓
📋 Quote history with filtering
📋 Status management and updates
📋 Quote to invoice conversion
📋 Automatic expiration handling
    ↓
Uses: DevisService (Provider) + FacturesService
```

#### **👥 Client Management**
```dart
ClientScreen
    ↓
📋 Client CRUD operations with forms
📋 Real-time search functionality
📋 Contact information management
📋 Discount configuration
📋 Responsive UI with empty states
    ↓
Uses: ClientService + Form validation
```

#### **🧾 Invoice Management**
```dart
FactureScreen
    ↓
📋 Invoice listing and management
📋 Status tracking and filtering
📋 Payment management
📋 Statistics dashboard
    ↓
FactureViewerScreen
    ↓
📋 PDF generation and preview
📋 Download and sharing capabilities
📋 Print functionality
    ↓
Uses: FacturesService (Provider) + PDF generation
```

#### **📊 Reports & Analytics**
```dart
RapportScreen
    ↓
📋 Business analytics dashboard
📋 Revenue tracking and statistics
📋 Chart visualizations
📋 Export capabilities
    ↓
ProfileScreen
    ↓
📋 User profile management
📋 Settings configuration
📋 Account information updates
    ↓
Uses: DatabaseAuthService + ImageService
```

---

## 🔄 **Data Flow Patterns**

### **Quote Creation Process:**
```
User Input → DevisScreen (Multi-step wizard)
    ↓
Step 1: Client Selection → ClientService.getAllClients()
Step 2: Article Management → DevisService.addArticle()
Step 3: Settings Configuration → DevisService.setTauxTVA() + setDateValidite()
Step 4: Review & Generation → DevisService.saveDevis()
    ↓
DatabaseHelper.insertDevis() → SQLite
    ↓
PDF Generation → PdfViewerScreen
```

### **Invoice Creation Process:**
```
Approved Devis → HistoriqueDevisScreen
    ↓
User clicks "Generate Invoice" → Date picker for due date
    ↓
FacturesService.createFactureFromDevisWithDueDate()
    ↓
Facture.fromDevisWithDueDate() → DatabaseHelper.insertFacture()
    ↓
FactureViewerScreen → PDF generation and download
```

### **Client Management Process:**
```
ClientScreen → Search input
    ↓
Real-time filtering → _filterClients()
    ↓
CRUD operations → ClientService methods
    ↓
DatabaseHelper client operations → SQLite
    ↓
UI updates with search results
```

### **Authentication & State Management:**
```
DatabaseAuthService
    ↓
StreamController<bool> authStateChanges
    ↓
AuthWrapper in main.dart
    ↓
Route decision: LoginScreen vs HomePage
    ↓
Provider pattern for DevisService & FacturesService
    ↓
Real-time UI updates across all screens
```

---

## 🎯 **Key Design Patterns**

### **1. Provider Pattern (State Management)**
- **DevisService**: ChangeNotifier for quote management state
- **FacturesService**: ChangeNotifier for invoice management state
- **MultiProvider**: Centralized state management in main.dart

### **2. Singleton Pattern**
- **ImageService**: Single instance for Cloudinary operations
- **DatabaseHelper**: Centralized database access with instance pattern

### **3. Repository Pattern**
- **DatabaseHelper**: Abstracts database operations
- **Service Classes**: Business logic layer over database operations
- **Client/Devis/Factures Services**: Domain-specific repositories

### **4. Wizard Pattern**
- **DevisScreen**: Multi-step quote creation process
- **Step-by-step validation**: Progressive form completion
- **State preservation**: Maintains progress between steps

### **5. Observer Pattern**
- **ChangeNotifier Services**: Automatic UI updates
- **Provider Consumer widgets**: Reactive UI components
- **Real-time synchronization**: Instant updates across screens

### **6. Cross-Platform Compatibility**
- **Platform Detection**: `kIsWeb` for web-specific logic
- **File Handling**: `File` for mobile, `Uint8List` for web
- **Database**: SQLite for mobile, IndexedDB for web
- **PDF Generation**: Platform-specific implementations

---

## 🔧 **Service Dependencies**

```
Main App
    ├── MultiProvider setup → DevisService, FacturesService
    ├── AuthWrapper → DatabaseAuthService (auth state)
    └── Theme → Material Design 3 with custom branding

DevisService (ChangeNotifier)
    ├── depends on → DatabaseHelper (persistence)
    ├── depends on → Client model (data structure)
    └── provides → Real-time quote management state

FacturesService (ChangeNotifier)  
    ├── depends on → DatabaseHelper (persistence)
    ├── depends on → Facture model (data structure)
    ├── depends on → DevisService (quote integration)
    └── provides → Real-time invoice management state

ClientService
    ├── depends on → DatabaseHelper (persistence)
    ├── depends on → Client model (data structure)
    └── provides → Client CRUD operations

DatabaseAuthService
    ├── depends on → DatabaseHelper (data persistence)
    ├── depends on → ImageService (file uploads)
    ├── depends on → User model (data structure)
    └── provides → Authentication state management

Homepage
    ├── depends on → DevisService (Provider - statistics)
    ├── depends on → DatabaseAuthService (user info)
    └── navigates to → All major app screens

DevisScreen
    ├── depends on → DevisService (Provider - state management)
    ├── depends on → ClientService (client selection)
    └── navigates to → PdfViewerScreen

HistoriqueDevisScreen
    ├── depends on → DevisService (Provider - quote list)
    ├── depends on → FacturesService (invoice creation)
    └── provides → Quote status management

ClientScreen
    ├── depends on → ClientService (CRUD operations)
    └── provides → Search and filter functionality

FactureScreen
    ├── depends on → FacturesService (Provider - invoice list)
    └── navigates to → FactureViewerScreen

PDF Viewers
    ├── depends on → PDF generation services
    ├── depends on → File system operations
    └── provides → Download, share, print functionality
```

---

## 📊 **Configuration Management**

### **🔧 App Config (app_config.dart)**
```dart
AppConfig
    ↓
📋 Cloudinary credentials and settings
📋 Database configuration parameters
📋 PDF generation settings
📋 Email service configuration
📋 Image processing and optimization settings
📋 App-wide constants and validation rules
    ↓
Used by: ImageService, DatabaseHelper, EmailService, PDF generators
```

**Configuration Categories:**
- **Cloudinary**: API credentials, image transformations, upload settings
- **Database**: SQLite configuration, table schemas, migration settings
- **PDF**: Page formats, styling, branding elements
- **Email**: SMTP settings, templates, sending configurations
- **Images**: Size limits, quality settings, compression ratios
- **Validation**: Password requirements, file formats, business rules
- **UI**: Theme colors, animation durations, layout constants

---

## 🚀 **Application Lifecycle**

1. **App Start**: `main()` → Database initialization → Provider setup
2. **Auth Check**: AuthWrapper checks authentication state via stream
3. **Route Decision**: Login screen vs Homepage based on auth status
4. **User Interaction**: Multi-step forms, real-time search, status updates
5. **Data Processing**: Services handle business logic with Provider pattern
6. **State Updates**: ChangeNotifier services notify UI consumers
7. **Navigation**: Context-aware routing with proper state preservation
8. **PDF Generation**: On-demand document creation with download/share
9. **Database Sync**: Real-time updates with automatic expiration handling
10. **Cross-Screen Updates**: Provider ensures consistency across all screens

## 🔄 **Key Features & Flows**

### **📋 Quote Management Flow**
- Multi-step wizard with client selection, article management, and settings
- Real-time calculations with TVA and discount handling
- Automatic expiration detection and status updates
- PDF generation with custom branding and layouts
- Status management (En attente → Approuvé → Facture)

### **🧾 Invoice Management Flow**  
- One-click conversion from approved quotes
- Custom due date selection with date picker
- Payment tracking and status management
- PDF generation with invoice-specific formatting
- Integration with quote history for seamless workflow

### **👥 Client Management Flow**
- Real-time search with multiple field filtering
- CRUD operations with form validation
- Discount configuration and application
- Integration with quote creation workflow
- Responsive UI with empty states and loading indicators

### **📊 Analytics & Reporting Flow**
- Real-time statistics calculation from database
- Revenue tracking and trend analysis
- Export capabilities for business reporting
- Integration with quote and invoice data
- Visual charts and performance metrics

This architecture provides a robust, scalable, and maintainable codebase with clean separation of concerns, efficient state management, and excellent user experience! 🎉
