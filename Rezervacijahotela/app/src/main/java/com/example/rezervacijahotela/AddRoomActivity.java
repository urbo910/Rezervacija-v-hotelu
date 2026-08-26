package com.example.rezervacijahotela;

import android.os.Bundle;
import android.widget.Button;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;

import com.google.android.material.textfield.TextInputEditText;

public class AddRoomActivity extends AppCompatActivity {

    private TextInputEditText etRoomNumber, etRoomType, etPrice;
    private Button btnSaveRoom;
    private HotelDatabaseHelper dbHelper;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_add_room);

        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);
        if (getSupportActionBar() != null) {
            getSupportActionBar().setDisplayHomeAsUpEnabled(true);
        }
        toolbar.setNavigationOnClickListener(v -> getOnBackPressedDispatcher().onBackPressed());

        dbHelper = new HotelDatabaseHelper(this);
        etRoomNumber = findViewById(R.id.etRoomNumber);
        etRoomType = findViewById(R.id.etRoomType);
        etPrice = findViewById(R.id.etPrice);
        btnSaveRoom = findViewById(R.id.btnSaveRoom);

        btnSaveRoom.setOnClickListener(v -> {
            String number = etRoomNumber.getText().toString().trim();
            String type = etRoomType.getText().toString().trim();
            String priceStr = etPrice.getText().toString().trim();

            if (number.isEmpty() || type.isEmpty() || priceStr.isEmpty()) {
                Toast.makeText(this, R.string.fill_all_fields, Toast.LENGTH_SHORT).show();
                return;
            }

            double price;
            try {
                price = Double.parseDouble(priceStr);
            } catch (NumberFormatException e) {
                Toast.makeText(this, "Neveljaven vnos cene", Toast.LENGTH_SHORT).show();
                return;
            }
            if (price <= 0) {
                Toast.makeText(this, R.string.positive_price, Toast.LENGTH_SHORT).show();
                return;
            }

            long id = dbHelper.insertRoom(number, type, price);
            if (id == -1) {
                Toast.makeText(this, R.string.error_unique_room, Toast.LENGTH_SHORT).show();
            } else {
                Toast.makeText(this, R.string.room_added, Toast.LENGTH_SHORT).show();
                finish();
            }
        });
    }
}
