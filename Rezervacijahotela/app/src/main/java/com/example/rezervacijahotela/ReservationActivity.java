package com.example.rezervacijahotela;

import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;
import androidx.core.util.Pair;

import com.google.android.material.datepicker.CalendarConstraints;
import com.google.android.material.datepicker.MaterialDatePicker;
import com.google.android.material.textfield.TextInputEditText;

import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;
import java.util.concurrent.TimeUnit;

/**
 * Aktivnost za kreiranje rezervacije.
 * Omogoča izbiro datumov, ki niso že zasedeni, in izračuna ceno.
 */
public class ReservationActivity extends AppCompatActivity {

    private TextView tvTotalPrice;
    private TextInputEditText etGuestName, etCheckIn, etCheckOut;
    private HotelDatabaseHelper dbHelper;
    private Room room;
    private final SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.getDefault());

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_reservation);

        // Nastavitev Toolbara
        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);
        if (getSupportActionBar() != null) {
            getSupportActionBar().setDisplayHomeAsUpEnabled(true);
        }
        // Sodoben način za gumb nazaj
        toolbar.setNavigationOnClickListener(v -> getOnBackPressedDispatcher().onBackPressed());

        dbHelper = new HotelDatabaseHelper(this);

        // Varno pridobivanje objekta sobe iz intenta
        room = getIntent().getSerializableExtra("room", Room.class);

        // Povezava gradnikov
        TextView tvResRoomInfo = findViewById(R.id.tvResRoomInfo);
        TextView tvPriceInfo = findViewById(R.id.tvPriceInfo);
        tvTotalPrice = findViewById(R.id.tvTotalPrice);
        etGuestName = findViewById(R.id.etGuestName);
        etCheckIn = findViewById(R.id.etCheckIn);
        etCheckOut = findViewById(R.id.etCheckOut);
        Button btnConfirmReserve = findViewById(R.id.btnConfirmReserve);

        if (room != null) {
            tvResRoomInfo.setText(getString(R.string.room_info_format, room.getRoomNumber(), room.getRoomType()));
            tvPriceInfo.setText(getString(R.string.price_info_format, room.getPrice()));
        }

        // Ko kliknemo na polje za datum, se odpre koledar
        View.OnClickListener dateClickListener = v -> showRangePicker();
        etCheckIn.setOnClickListener(dateClickListener);
        etCheckOut.setOnClickListener(dateClickListener);

        // Preprečimo ročno tipkanje v polja za datum
        etCheckIn.setFocusable(false);
        etCheckOut.setFocusable(false);

        btnConfirmReserve.setOnClickListener(v -> {
            // Preverjanje null vrednosti pred uporabo .toString()
            if (etGuestName.getText() == null || etCheckIn.getText() == null || etCheckOut.getText() == null) {
                return;
            }

            String guestName = etGuestName.getText().toString().trim();
            String checkIn = etCheckIn.getText().toString().trim();
            String checkOut = etCheckOut.getText().toString().trim();

            if (guestName.isEmpty() || checkIn.isEmpty() || checkOut.isEmpty()) {
                Toast.makeText(this, R.string.fill_all_fields, Toast.LENGTH_SHORT).show();
                return;
            }

            // Poskus rezervacije v bazi
            long id = dbHelper.reserveRoom(guestName, room.getId(), checkIn, checkOut);
            if (id != -1) {
                Toast.makeText(this, R.string.reservation_success, Toast.LENGTH_SHORT).show();
                finish(); // Uspešno, zapremo zaslon
            } else {
                Toast.makeText(this, R.string.room_not_available, Toast.LENGTH_SHORT).show();
            }
        });
    }

    /**
     * Prikaže koledar za izbiro razpona datumov.
     * Zasedeni datumi so onemogočeni (sivi), kar preprečuje prekrivanje rezervacij.
     */
    private void showRangePicker() {
        if (room == null) return;

        // Pridobimo že rezervirane termine iz baze
        List<long[]> reservedRanges = dbHelper.getReservedRanges(room.getId());

        CalendarConstraints.Builder constraintsBuilder = new CalendarConstraints.Builder();
        constraintsBuilder.setValidator(new CalendarConstraints.DateValidator() {
            @Override
            public boolean isValid(long date) {
                // Onemogoči pretekle datume
                if (date < MaterialDatePicker.todayInUtcMilliseconds()) return false;
                
                // Onemogoči vse datume, ki so že rezervirani
                for (long[] range : reservedRanges) {
                    if (date >= range[0] && date <= range[1]) {
                        return false;
                    }
                }
                return true;
            }

            @Override
            public int describeContents() { return 0; }
            @Override
            public void writeToParcel(@NonNull android.os.Parcel dest, int flags) {}
        });

        // Ustvarimo izbirnik razpona datumov
        MaterialDatePicker<Pair<Long, Long>> picker = MaterialDatePicker.Builder.dateRangePicker()
                .setTitleText("Izberite termin bivanja")
                .setCalendarConstraints(constraintsBuilder.build())
                // Tukaj bi lahko dodali stil pickerja za modro barvo, če bi bilo potrebno
                .build();

        picker.addOnPositiveButtonClickListener(selection -> {
            if (selection != null && selection.first != null && selection.second != null) {
                Calendar cal = Calendar.getInstance(TimeZone.getTimeZone("UTC"));
                
                // Nastavi Check-in datum
                cal.setTimeInMillis(selection.first);
                String checkIn = sdf.format(cal.getTime());
                etCheckIn.setText(checkIn);
                
                // Nastavi Check-out datum
                cal.setTimeInMillis(selection.second);
                String checkOut = sdf.format(cal.getTime());
                etCheckOut.setText(checkOut);
                
                // Izračunaj skupno ceno glede na število noči
                updateTotalPrice(selection.first, selection.second);
            }
        });

        picker.show(getSupportFragmentManager(), "range_picker");
    }

    /**
     * Izračuna skupno ceno bivanja.
     */
    private void updateTotalPrice(long start, long end) {
        long diffInMillis = Math.abs(end - start);
        long diffInDays = TimeUnit.DAYS.convert(diffInMillis, TimeUnit.MILLISECONDS);

        if (diffInDays > 0) {
            double totalPrice = diffInDays * room.getPrice();
            tvTotalPrice.setText(getString(R.string.total_price_format, totalPrice, (int) diffInDays));
            tvTotalPrice.setVisibility(View.VISIBLE);
        } else {
            tvTotalPrice.setVisibility(View.GONE);
        }
    }
}
