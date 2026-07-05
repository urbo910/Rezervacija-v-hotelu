package com.example.myapplication;

import android.graphics.drawable.ColorDrawable;
import android.os.Bundle;
import android.view.View;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.content.ContextCompat;

/**
 * Glavna aktivnost aplikacije SimpleAsyncTask.
 */
public class MainActivity extends AppCompatActivity {

    // Ključ za shranjevanje stanja besedila ob rotaciji
    private static final String TEXT_STATE = "currentText";

    // TextView za prikaz rezultatov
    private TextView mTextView;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        // Povežemo TextView iz XML datoteke
        mTextView = findViewById(R.id.textView1);

        // Nastavitev modre vrstice, naslova in odstranitev sence
        if (getSupportActionBar() != null) {
            getSupportActionBar().setBackgroundDrawable(new ColorDrawable(ContextCompat.getColor(this, R.color.colorPrimary)));
            getSupportActionBar().setTitle("SimpleAsyncTask");
            getSupportActionBar().setDisplayShowTitleEnabled(true);
            getSupportActionBar().setElevation(0);
        }

        // Nastavitev barve statusne vrstice (tista na samem vrhu pri uri)
        if (getWindow() != null) {
            getWindow().setStatusBarColor(ContextCompat.getColor(this, R.color.colorPrimaryDark));
        }

        // Obnovitev besedila, če je bilo shranjeno
        if (savedInstanceState != null && mTextView != null) {
            mTextView.setText(savedInstanceState.getString(TEXT_STATE));
        }
    }

    /**
     * Metoda, ki se pokliče ob kliku na gumb "Start Task".
     *
     * @param view Gumb, ki je bil kliknjen.
     */
    public void startTask(View view) {
        if (mTextView != null) {
            // Izpis sporočila o spanju
            mTextView.setText(R.string.napping);

            // Zagon opravila v ozadju
            new SimpleAsyncTask(mTextView).execute();
        }
    }

    /**
     * Shrani vsebino TextView, da se ohrani ob rotaciji zaslona.
     */
    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        if (mTextView != null) {
            outState.putString(TEXT_STATE, mTextView.getText().toString());
        }
    }
}
