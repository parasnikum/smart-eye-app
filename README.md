---

# **Smart-Eye Visual Assistance**

### *AI-Powered Navigation & Safety App for the Visually Impaired*

Smart-Eye Visual Assistance is an accessibility-focused Flutter application designed to help visually-impaired individuals navigate both indoor and outdoor environments with ease.
Using **voice guidance**, **double-tap interactions**, **text-to-speech**, and **emergency support**, Smart-Eye ensures safe and intuitive mobility for users.

---

## 🚀 **Features**

### 🔊 **Voice Interaction**

* Single-tap → Voice feedback: speaks the button name.
* Double-tap → Performs the actual action (e.g., open screen, toggle setting).

### 🗺️ **Navigation**

* Start navigation with voice guidance.
* Optimized UI for low-vision users.

### 📍 **Current Location**

* Speak current location.
* Send location to a trusted contact.
* Share via SMS.
* Copy location with a double-tap.

### 🚨 **Emergency SOS**

* Sends emergency alert to the saved contact.
* Speaks confirmation using TTS.
* Large, high-contrast SOS button for quick access.

### ⚙️ **Settings**

* Toggle voice feedback
* Toggle notifications
* Change language (English, Hindi, Marathi, Gujarati, Spanish)
* Add emergency contact
* All settings accessible via voice prompts + double-tap action.

---

## 🧭 **User Interaction Model**

To support visually-impaired users, this app follows a consistent gesture pattern:

| Gesture        | Function                                              |
| -------------- | ----------------------------------------------------- |
| **Single Tap** | Speaks the name/function of the button                |
| **Double Tap** | Executes the action (navigate, toggle, confirm, etc.) |

This aligns with accessibility standards used in screen readers like **TalkBack** and **VoiceOver**.

---

## 📱 **Screens Included**

* **Home Screen**
* **Current Location**
* **Navigation Start**
* **Emergency SOS**
* **Settings**
* Sub-menus for contact addition and toggles

---

## 🛠️ **Tech Stack**

* **Flutter** (Dart)
* **flutter_tts** for text-to-speech
* Material UI
* Accessibility-focused UI patterns


---

## 🔧 **Setup & Installation**

### 1️⃣ Clone the repository

```bash
git clone https://github.com/parasnikum/smart-eye-app.git
cd smart-eye-app
```

### 2️⃣ Install dependencies

```bash
flutter pub get
```

### 3️⃣ Run the application

```bash
flutter run
```

---

## 📌 **Future Enhancements**

* AI obstacle detection
* Indoor navigation using BLE
* Real-time GPS voice directions
* Voice command input
* Camera-based object recognition

---

## ❤️ **Built For Accessibility**

Smart-Eye’s mission is to empower visually-impaired individuals with independence, safety, and confidence while navigating everyday environments.
