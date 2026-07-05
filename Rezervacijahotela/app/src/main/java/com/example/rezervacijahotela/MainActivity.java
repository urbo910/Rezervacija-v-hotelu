package com.example.rezervacijahotela;

import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.app.AppCompatDelegate;
import androidx.appcompat.widget.Toolbar;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.floatingactionbutton.FloatingActionButton;

import java.util.List;

public class MainActivity extends AppCompatActivity implements RoomAdapter.OnRoomActionListener {

    private RecyclerView rvRooms;
    private RoomAdapter adapter;
    private HotelDatabaseHelper dbHelper;
    private FloatingActionButton fabAddRoom;
    
    private String currentSort = null;
    private String currentFilter = null;
    private String userRole = "user";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);
        // Get user role
        SharedPreferences pref = getSharedPreferences("UserPrefs", MODE_PRIVATE);
        userRole = pref.getString("role", "user");

        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);

        dbHelper = new HotelDatabaseHelper(this);
        rvRooms = findViewById(R.id.rvRooms);
        fabAddRoom = findViewById(R.id.fabAddRoom);

        // Hide FAB if not admin
        if (!"admin".equals(userRole)) {
            fabAddRoom.setVisibility(View.GONE);
        }

        rvRooms.setLayoutManager(new LinearLayoutManager(this));
        loadRooms();

        fabAddRoom.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, AddRoomActivity.class);
            startActivity(intent);
        });

        com.google.android.material.bottomnavigation.BottomNavigationView bottomNav = findViewById(R.id.bottom_navigation);
        bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_home) {
                loadRooms();
                return true;
            } else if (id == R.id.nav_search) {
                startActivity(new Intent(this, SearchActivity.class));
                return true;
            } else if (id == R.id.nav_reservations) {
                startActivity(new Intent(this, ReservationHistoryActivity.class));
                return true;
            } else if (id == R.id.nav_about) {
                startActivity(new Intent(this, AboutActivity.class));
                return true;
            }
            return false;
        });
    }

    private void loadRooms() {
        List<Room> rooms = dbHelper.getAllRooms(currentSort, currentFilter);
        if (adapter == null) {
            adapter = new RoomAdapter(rooms, userRole, this);
            rvRooms.setAdapter(adapter);
        } else {
            adapter.updateData(rooms);
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        loadRooms();
    }

    @Override
    public boolean onCreateOptionsMenu(Menu menu) {
        getMenuInflater().inflate(R.menu.main_menu, menu);
        return true;
    }

    @Override
    public boolean onOptionsItemSelected(@NonNull MenuItem item) {
        int id = item.getItemId();
        
        if (id == R.id.action_theme_toggle) {
            int currentMode = AppCompatDelegate.getDefaultNightMode();
            if (currentMode == AppCompatDelegate.MODE_NIGHT_YES) {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO);
            } else {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES);
            }
            return true;
        } else if (id == R.id.action_logout) {
            SharedPreferences pref = getSharedPreferences("UserPrefs", MODE_PRIVATE);
            pref.edit().clear().apply();
            startActivity(new Intent(this, LoginActivity.class));
            finish();
            return true;
        } else if (id == R.id.sort_price_asc) {
            currentSort = HotelDatabaseHelper.COLUMN_ROOM_PRICE + " ASC";
            loadRooms();
            return true;
        } else if (id == R.id.sort_price_desc) {
            currentSort = HotelDatabaseHelper.COLUMN_ROOM_PRICE + " DESC";
            loadRooms();
            return true;
        } else if (id == R.id.sort_number) {
            currentSort = HotelDatabaseHelper.COLUMN_ROOM_NUMBER + " ASC";
            loadRooms();
            return true;
        } else if (id == R.id.filter_all) {
            currentFilter = null;
            loadRooms();
            return true;
        } else if (id == R.id.filter_available) {
            currentFilter = "Available";
            loadRooms();
            return true;
        } else if (id == R.id.filter_reserved) {
            currentFilter = "Reserved";
            loadRooms();
            return true;
        }

        return super.onOptionsItemSelected(item);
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
                .setPositiveButton(R.string.yes, (dialog, which) -> {
                    dbHelper.deleteRoom(room.getId());
                    loadRooms();
                    Toast.makeText(MainActivity.this, R.string.room_deleted, Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton(R.string.no, null)
                .show();
    }
}
