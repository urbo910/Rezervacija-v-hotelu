package com.example.rezervacijahotela;

import android.os.Bundle;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.Spinner;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;

import com.google.android.material.textfield.TextInputEditText;

public class EditRoomActivity extends AppCompatActivity {

    private TextInputEditText etRoomNumber, etRoomType, etPrice;
    private Spinner spinnerStatus;
    private Button btnUpdateRoom;
    private HotelDatabaseHelper dbHelper;
    private Room room;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_edit_room);

        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);
        if (getSupportActionBar() != null) {
            getSupportActionBar().setDisplayHomeAsUpEnabled(true);
        }
        toolbar.setNavigationOnClickListener(v -> getOnBackPressedDispatcher().onBackPressed());

        dbHelper = new HotelDatabaseHelper(this);
        room = getIntent().getSerializableExtra("room", Room.class);

        etRoomNumber = findViewById(R.id.etEditRoomNumber);
        etRoomType = findViewById(R.id.etEditRoomType);
        etPrice = findViewById(R.id.etEditPrice);
        spinnerStatus = findViewById(R.id.spinnerStatus);
        btnUpdateRoom = findViewById(R.id.btnUpdateRoom);

        // Setup Spinner
        String[] statuses = {getString(R.string.available), getString(R.string.reserved)};
        ArrayAdapter<String> adapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, statuses);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spinnerStatus.setAdapter(adapter);

        // Populate fields
        if (room != null) {
            etRoomNumber.setText(room.getRoomNumber());
            etRoomType.setText(room.getRoomType());
            etPrice.setText(String.valueOf(room.getPrice()));
            int selection = room.getStatus().equals("Available") ? 0 : 1;
            spinnerStatus.setSelection(selection);
        }

        btnUpdateRoom.setOnClickListener(v -> {
            String number = etRoomNumber.getText().toString().trim();
            String type = etRoomType.getText().toString().trim();
            String priceStr = etPrice.getText().toString().trim();
            
            int selectedPos = spinnerStatus.getSelectedItemPosition();
            String status = selectedPos == 0 ? "Available" : "Reserved";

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
            
            if (room != null) {
                dbHelper.updateRoom(room.getId(), number, type, price, status);
                Toast.makeText(this, R.string.room_updated, Toast.LENGTH_SHORT).show();
                finish();
            }
        });
    }
}
