package com.example.rezervacijahotela;

import android.content.Intent;
import android.os.Bundle;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import java.util.List;

public class ReservationHistoryActivity extends AppCompatActivity implements ReservationAdapter.OnReservationActionListener {

    private RecyclerView rvHistory;
    private ReservationAdapter adapter;
    private HotelDatabaseHelper dbHelper;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_reservation_history);

        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);
        if (getSupportActionBar() != null) {
            getSupportActionBar().setDisplayHomeAsUpEnabled(true);
        }
        toolbar.setNavigationOnClickListener(v -> getOnBackPressedDispatcher().onBackPressed());

        dbHelper = new HotelDatabaseHelper(this);
        rvHistory = findViewById(R.id.rvReservationHistory);

        rvHistory.setLayoutManager(new LinearLayoutManager(this));
        loadReservations();

        com.google.android.material.bottomnavigation.BottomNavigationView bottomNav = findViewById(R.id.bottom_navigation);
        bottomNav.setSelectedItemId(R.id.nav_reservations);
        bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_home) {
                startActivity(new Intent(this, MainActivity.class));
                finish();
                return true;
            } else if (id == R.id.nav_search) {
                startActivity(new Intent(this, SearchActivity.class));
                finish();
                return true;
            } else if (id == R.id.nav_reservations) {
                return true;
            } else if (id == R.id.nav_about) {
                startActivity(new Intent(this, AboutActivity.class));
                finish();
                return true;
            }
            return false;
        });
    }

    private void loadReservations() {
        List<Reservation> reservations = dbHelper.getReservations();
        if (adapter == null) {
            adapter = new ReservationAdapter(reservations, this);
            rvHistory.setAdapter(adapter);
        } else {
            adapter.updateData(reservations);
        }
    }

    @Override
    public void onCancel(Reservation reservation) {
        new AlertDialog.Builder(this)
                .setTitle(R.string.cancel_reservation_title)
                .setMessage(R.string.cancel_reservation_confirm)
                .setPositiveButton(R.string.yes, (dialog, which) -> {
                    dbHelper.cancelReservation(reservation.getId(), reservation.getRoomId());
                    loadReservations();
                    Toast.makeText(this, R.string.reservation_cancelled, Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton(R.string.no, null)
                .show();
    }
}
