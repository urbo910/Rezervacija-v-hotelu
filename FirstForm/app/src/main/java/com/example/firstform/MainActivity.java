package com.example.firstform;

import android.os.Bundle;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.RadioButton;
import android.widget.RadioGroup;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

public class MainActivity extends AppCompatActivity {

    private EditText etUsername, etFullName, etCountry, etEmail, etPhone, etPassword;
    private RadioGroup rgGender;
    private CheckBox cbTerms;
    private Button btnCreate;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.activity_main);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        // Initialize views
        etUsername = findViewById(R.id.editTextText);
        etFullName = findViewById(R.id.editTextText3);
        etCountry = findViewById(R.id.editTextText4);
        etEmail = findViewById(R.id.editTextTextEmailAddress);
        etPhone = findViewById(R.id.editTextPhone);
        etPassword = findViewById(R.id.editTextTextPassword);
        rgGender = findViewById(R.id.radioGroup);
        cbTerms = findViewById(R.id.checkBox);
        btnCreate = findViewById(R.id.button);

        btnCreate.setOnClickListener(v -> {
            showDetailsDialog();
        });
    }

    private void showDetailsDialog() {
        String username = etUsername.getText().toString();
        String name = etFullName.getText().toString();
        String country = etCountry.getText().toString();
        String email = etEmail.getText().toString();
        String phone = etPhone.getText().toString();
        String password = etPassword.getText().toString();

        int selectedGenderId = rgGender.getCheckedRadioButtonId();
        String gender = "Not specified";
        if (selectedGenderId != -1) {
            RadioButton selectedRadioButton = findViewById(selectedGenderId);
            gender = selectedRadioButton.getText().toString();
        }

        String termsAccepted = cbTerms.isChecked() ? "Yes" : "No";

        StringBuilder details = new StringBuilder();
        details.append("Username: ").append(username).append("\n");
        details.append("Name: ").append(name).append("\n");
        details.append("Country: ").append(country).append("\n");
        details.append("Email: ").append(email).append("\n");
        details.append("Phone: ").append(phone).append("\n");
        details.append("Password: ").append(password).append("\n");
        details.append("Gender: ").append(gender).append("\n");
        details.append("Terms Accepted: ").append(termsAccepted);

        new AlertDialog.Builder(this)
                .setTitle("Registration Details")
                .setMessage(details.toString())
                .setPositiveButton("OK", null)
                .show();
    }
}