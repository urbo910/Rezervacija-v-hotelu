package com.example.myapplication;

import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.TextView;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.google.android.material.floatingactionbutton.FloatingActionButton;
import com.google.android.material.snackbar.Snackbar;

public class MainActivity extends AppCompatActivity {

    Button button;
    FloatingActionButton floatingActionButton;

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

        button = findViewById(R.id.button);
        floatingActionButton = findViewById(R.id.floatingActionButton);

        // 1. Gumb "Log in": Kvadraten temen Snackbar na dnu brez ikone
        button.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showDarkSquaredSnackbar(v, "My first Android Studio application!");
            }
        });

        // 2. FAB: Kvadraten temen Snackbar na dnu brez ikone
        floatingActionButton.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showDarkSquaredSnackbar(v, "Just another option for button.");
            }
        });
    }

    /**
     * Prikaže temen, kvadraten Snackbar na samem dnu zaslona brez ikone.
     */
    private void showDarkSquaredSnackbar(View view, String message) {
        Snackbar snackbar = Snackbar.make(view, message, Snackbar.LENGTH_LONG);
        View snackbarView = snackbar.getView();

        // Odstranimo privzeti Material tint
        snackbarView.setBackgroundTintList(ColorStateList.valueOf(Color.TRANSPARENT));

        // Nastavimo popolnoma kvadratno temno ozadje
        GradientDrawable shape = new GradientDrawable();
        shape.setCornerRadius(0); // Kvadratno
        shape.setColor(Color.parseColor("#121212")); // Zelo temno sivo / črno
        snackbarView.setBackground(shape);

        // Raztegnemo čez celotno širino na dnu
        FrameLayout.LayoutParams params = (FrameLayout.LayoutParams) snackbarView.getLayoutParams();
        params.width = FrameLayout.LayoutParams.MATCH_PARENT;
        params.leftMargin = 0;
        params.rightMargin = 0;
        params.bottomMargin = 0;
        snackbarView.setLayoutParams(params);

        // Bela barva besedila in odstranitev ikone
        TextView textView = snackbarView.findViewById(com.google.android.material.R.id.snackbar_text);
        if (textView != null) {
            textView.setTextColor(Color.WHITE);
            textView.setCompoundDrawablesWithIntrinsicBounds(0, 0, 0, 0); // Brez ikone
        }

        snackbar.show();
    }
}
