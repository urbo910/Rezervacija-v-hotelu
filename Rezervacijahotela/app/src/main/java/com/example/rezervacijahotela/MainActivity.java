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

/**
 * Glavna aktivnost aplikacije, ki prikazuje seznam sob.
 */
public class MainActivity extends AppCompatActivity implements RoomAdapter.OnRoomActionListener {

    private RecyclerView rvRooms; // Komponenta za prikaz seznama
    private RoomAdapter adapter; // Povezovalnik med podatki in seznamom
    private HotelDatabaseHelper dbHelper; // Pripomoček za delo z bazo
    private FloatingActionButton fabAddRoom; // Gumb za dodajanje nove sobe (samo za admina)
    
    private String currentSort = null; // Shranjuje trenutno izbrano razvrščanje
    private String currentFilter = null; // Shranjuje trenutni filter (prosto/zasedeno)
    private String userRole = "user"; // Vloga trenutno prijavljenega uporabnika

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        // Nastavitev teme (temna/svetla) glede na shranjene nastavitve uporabnika
        SharedPreferences themePref = getSharedPreferences("ThemePrefs", MODE_PRIVATE);
        boolean isDarkMode = themePref.getBoolean("isDarkMode", false);
        if (isDarkMode) {
            AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES);
        } else {
            AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO);
        }

        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main); // Nastavi grafični vmesnik

        // Pridobi vlogo uporabnika iz nastavitev (shranjeno ob prijavi)
        SharedPreferences pref = getSharedPreferences("UserPrefs", MODE_PRIVATE);
        userRole = pref.getString("role", "user");

        // Nastavitev zgornje vrstice (Toolbar)
        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);

        dbHelper = new HotelDatabaseHelper(this);
        rvRooms = findViewById(R.id.rvRooms);
        fabAddRoom = findViewById(R.id.fabAddRoom);

        // Če uporabnik ni administrator, skrijemo gumb za dodajanje sob
        if (!"admin".equals(userRole)) {
            fabAddRoom.setVisibility(View.GONE);
        }

        // Nastavitev RecyclerView-a (seznam se bo prikazoval vertikalno)
        rvRooms.setLayoutManager(new LinearLayoutManager(this));
        loadRooms(); // Pokliče metodo za nalaganje sob iz baze

        // Klik na gumb "+" odpre zaslon za dodajanje sobe
        fabAddRoom.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, AddRoomActivity.class);
            startActivity(intent);
        });

        // Nastavitev spodnje navigacije (domov, iskanje, rezervacije, o nas)
        com.google.android.material.bottomnavigation.BottomNavigationView bottomNav = findViewById(R.id.bottom_navigation);
        bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_home) {
                loadRooms(); // Osveži seznam sob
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

    /**
     * Naloži sobe iz baze glede na filtre in jih prikaže v seznamu.
     */
    private void loadRooms() {
        List<Room> rooms = dbHelper.getAllRooms(currentSort, currentFilter);
        if (adapter == null) {
            // Če adapter še ne obstaja, ga ustvari
            adapter = new RoomAdapter(rooms, userRole, this);
            rvRooms.setAdapter(adapter);
        } else {
            // Če že obstaja, samo posodobi podatke
            adapter.updateData(rooms);
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        // Osveži seznam, ko se uporabnik vrne na ta zaslon (npr. po dodajanju sobe)
        loadRooms();
    }

    @Override
    public boolean onCreateOptionsMenu(Menu menu) {
        // Ustvari zgornji meni (tri pike)
        getMenuInflater().inflate(R.menu.main_menu, menu);
        return true;
    }

    @Override
    public boolean onOptionsItemSelected(@NonNull MenuItem item) {
        int id = item.getItemId();
        
        // Logika za preklop teme
        if (id == R.id.action_theme_toggle) {
            SharedPreferences themePref = getSharedPreferences("ThemePrefs", MODE_PRIVATE);
            boolean isDarkMode = themePref.getBoolean("isDarkMode", false);
            
            if (isDarkMode) {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO);
                themePref.edit().putBoolean("isDarkMode", false).apply();
            } else {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES);
                themePref.edit().putBoolean("isDarkMode", true).apply();
            }
            return true;
        } 
        // Logika za odjavo
        else if (id == R.id.action_logout) {
            SharedPreferences pref = getSharedPreferences("UserPrefs", MODE_PRIVATE);
            pref.edit().clear().apply(); // Pobrišemo shranjeno sejo
            Intent intent = new Intent(this, LoginActivity.class);
            intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
            startActivity(intent);
            finish(); // Zapremo glavno okno
            return true;
        } 
        // Možnosti sortiranja
        else if (id == R.id.sort_price_asc) {
            currentSort = HotelDatabaseHelper.COLUMN_ROOM_PRICE + " ASC";
            loadRooms();
            return true;
        } 
        else if (id == R.id.sort_price_desc) {
            currentSort = HotelDatabaseHelper.COLUMN_ROOM_PRICE + " DESC";
            loadRooms();
            return true;
        }
        else if (id == R.id.sort_number) {
            currentSort = HotelDatabaseHelper.COLUMN_ROOM_NUMBER + " ASC";
            loadRooms();
            return true;
        }
        // Možnosti filtriranja
        else if (id == R.id.filter_available) {
            currentFilter = "Available";
            loadRooms();
            return true;
        }
        else if (id == R.id.filter_reserved) {
            currentFilter = "Reserved";
            loadRooms();
            return true;
        }
        else if (id == R.id.filter_all) {
            currentFilter = null;
            loadRooms();
            return true;
        }
        // ... ostale možnosti so podobne

        return super.onOptionsItemSelected(item);
    }

    // --- Implementacija metod iz RoomAdapter vmesnika ---

    @Override
    public void onReserve(Room room) {
        // Če je soba že rezervirana, pokaži opozorilo
        if ("Reserved".equals(room.getStatus())) {
            new AlertDialog.Builder(this)
                    .setTitle(R.string.room_already_reserved_title)
                    .setMessage(R.string.room_already_reserved_msg)
                    .setPositiveButton(R.string.ok, null)
                    .show();
        } else {
            // Odpri zaslon za novo rezervacijo
            Intent intent = new Intent(this, ReservationActivity.class);
            intent.putExtra("room", room); // Pošljemo sobo kot podatek
            startActivity(intent);
        }
    }

    @Override
    public void onEdit(Room room) {
        // Admin klikne na urejanje sobe
        Intent intent = new Intent(this, EditRoomActivity.class);
        intent.putExtra("room", room);
        startActivity(intent);
    }

    @Override
    public void onDelete(Room room) {
        // Admin potrdi brisanje sobe
        new AlertDialog.Builder(this)
                .setTitle(R.string.delete_room_title)
                .setMessage(getString(R.string.delete_room_confirm, room.getRoomNumber()))
                .setPositiveButton(R.string.yes, (dialog, which) -> {
                    dbHelper.deleteRoom(room.getId());
                    loadRooms(); // Osveži seznam
                    Toast.makeText(MainActivity.this, R.string.room_deleted, Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton(R.string.no, null)
                .show();
    }
}
