

# Pulso Lab



![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)

![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)

![Supabase](https://img.shields.io/badge/Supabase-3FCF8E?style=for-the-badge&logo=supabase&logoColor=white)

![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)



## Overview



Pulso Lab is an educational mobile application designed to help students develop practical skills in electrocardiogram (ECG) interpretation, artifact identification, and signal acquisition quality assessment.



The application combines interactive clinical cases, educational feedback, and acquisition simulation to support learning in biomedical engineering and healthcare education.



## Main Features



- User registration and authentication.

- Password recovery.

- Interactive ECG educational cases.

- ECG artifact and acquisition error identification.

- Multiple-choice questions with educational feedback.

- ECG acquisition quality simulator.

- Learning history.

- Additional ECG case management.

- Spanish-language educational content.



## Technologies Used



| Technology | Purpose |

|---|---|

| Flutter | Application development |

| Dart | Programming language |

| Supabase | Backend and authentication |

| PostgreSQL | Database management |

| SQL | Database structure and functions |

| Android Studio | Development environment |

| Git and GitHub | Version control |



## System Architecture



The application follows a client-server architecture:



```mermaid

flowchart TD

    A[User] --> B[Flutter Mobile Application]

    B --> C[Supabase Backend]

    C --> D[Authentication]

    C --> E[PostgreSQL Database]

    E --> F[ECG Cases]

    E --> G[Learning History]

    E --> H[Acquisition Scenarios]

    F --> B

    G --> B

    H --> B

```



## Project Structure



```text

pulso-lab/

├── android/

├── lib/

│   ├── main.dart

│   ├── welcome_screen.dart

│   ├── login_screen.dart

│   ├── register_screen.dart

│   ├── forgot_password_screen.dart

│   ├── home_screen.dart

│   ├── case_screen.dart

│   ├── acquisition_screen.dart

│   ├── history_screen.dart

│   ├── package_screen.dart

│   └── auth_ui.dart

├── supabase/

├── test/

├── web/

├── pubspec.yaml

├── pubspec.lock

└── README.md

```



## Installation and Setup



### Prerequisites



- Flutter SDK

- Dart SDK

- Android Studio

- Git

- Supabase account

- Android device or emulator



### 1. Clone the repository



```bash

git clone https://github.com/nazelipop/pulso-lab.git

cd pulso-lab

```



### 2. Install dependencies



```bash

flutter pub get

```



### 3. Configure Supabase



Create a Supabase project and review the SQL scripts included in the `supabase/` directory.



These scripts document the database development process, including:



- Initial database tables.

- ECG educational cases.

- ECG image references.

- Evaluation functions.

- Educational feedback.

- Acquisition quality scenarios.

- Package access management.

- Security policies.

- Spanish-language content.



Configure the Supabase project URL and publishable key in `lib/main.dart`.



The SQL scripts must be reviewed before execution, particularly temporary access and demonstration settings. ECG image resources may require additional configuration.



Never expose private Supabase keys or service-role credentials.



### 4. Run the application



```bash

flutter run

```



### 5. Build the Android APK



```bash

flutter build apk --release

```



## Educational Purpose



Pulso Lab was developed as an academic project to support practical learning in biomedical engineering, with an emphasis on ECG interpretation and signal acquisition quality.



## Disclaimer



This application is intended exclusively for educational purposes. It is not a medical diagnostic device and should not replace professional clinical judgment.



## Project Status



Academic prototype — under development.



---



**Pulso Lab | Biomedical Engineering & Technology**




