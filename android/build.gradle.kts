buildTypes {
    getByName("release") {
        // No signing config in public repo
        isMinifyEnabled = false
    }
}