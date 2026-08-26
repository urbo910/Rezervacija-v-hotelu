package com.example.rezervacijahotela;

import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.widget.Button;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.textfield.TextInputEditText;

import java.util.ArrayList;
import java.util.List;

public class SearchActivity extends AppCompatActivity implements RoomAdapter.OnRoomActionListener {

    private TextInputEditText etSearchQuery;
    private Button btnSearch;
    private RecyclerView rvSearchResults;
    private RoomAdapter adapter;
    private HotelDatabaseHelper dbHelper;
    private String userRole = "user";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_search);

        // Nastavitev Toolbara za Booking.com videz
        Toolbar toolbar = findViewById(R.id.toolbar);
        if (toolbar != null) {
            setSupportActionBar(toolbar);
            if (getSupportActionBar() != null) {
                getSupportActionBar().setDisplayHomeAsUpEnabled(true);
                getSupportActionBar().setTitle(R.string.search_rooms);
            }
            toolbar.setNavigationOnClickListener(v -> getOnBackPressedDispatcher().onBackPressed());
        }

        // Pridobitev vloge uporabnika iz SharedPreferences
        SharedPreferences pref = getSharedPreferences("UserPrefs", MODE_PRIVATE);
        userRole = pref.getString("role", "user");

        dbHelper = new HotelDatabaseHelper(this);
        etSearchQuery = findViewById(R.id.etSearchQuery);
        btnSearch = findViewById(R.id.btnSearch);
        rvSearchResults = findViewById(R.id.rvSearchResults);

        rvSearchResults.setLayoutManager(new LinearLayoutManager(this));
        
        // POPRAVEK: RoomAdapter zahteva 3 argumente (seznam, vloga, poslušalec)
        adapter = new RoomAdapter(new ArrayList<>(), userRole, this);
        rvSearchResults.setAdapter(adapter);

        btnSearch.setOnClickListener(v -> {
            if (etSearchQuery.getText() == null) return;
            String query = etSearchQuery.getText().toString().trim();
            if (query.isEmpty()) {
                Toast.makeText(this, R.string.enter_search_query, Toast.LENGTH_SHORT).show();
                return;
            }
            List<Room> results = dbHelper.searchRooms(query);
            adapter.updateData(results);
            if (results.isEmpty()) {
                Toast.makeText(this, R.string.no_rooms_found, Toast.LENGTH_SHORT).show();
            }
        });

        com.google.android.material.bottomnavigation.BottomNavigationView bottomNav = findViewById(R.id.bottom_navigation);
        bottomNav.setSelectedItemId(R.id.nav_search);
        bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_home) {
                startActivity(new Intent(this, MainActivity.class));
                finish();
                return true;
            } else if (id == R.id.nav_search) {
                return true;
            } else if (id == R.id.nav_reservations) {
                startActivity(new Intent(this, ReservationHistoryActivity.class));
                finish();
                return true;
            } else if (id == R.id.nav_about) {
                startActivity(new Intent(this, AboutActivity.class));
                finish();
                return true;
            }
            return false;
        });
    }

    @Override
    public void onReserve(Room room) {
        if ("Reserved".equals(room.getStatus())) {
            new AlertDialog.Builder(this)
                    .setTitle(R.string.room_already_reserved_title)
                    .setMessage(R.string.room_already_reserved_msg)
                    .setPositiveButton(R.string.ok, null)
                    .show();
        } else {
            Intent intent = new Intent(this, ReservationActivity.class);
            intent.putExtra("room", room);
            startActivity(intent);
        }
    }

    @Override
    public void onEdit(Room room) {
        Intent intent = new Intent(this, EditRoomActivity.class);
        intent.putExtra("room", room);
        startActivity(intent);
    }

    @Override
    public void onDelete(Room room) {
        new AlertDialog.Builder(this)
                .setTitle(R.string.delete_room_title)
                .setMessage(getString(R.string.delete_room_confirm, room.getRoomNumber()))
                .setPositiveButton(R.string.yes, (dialog, id) -> {
                    dbHelper.deleteRoom(room.getId());
                    btnSearch.performClick(); // Osveži iskanje
                    Toast.makeText(this, R.string.room_deleted, Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton(R.string.no, null)
                .show();
    }
}
