package com.example.helloconstraint;

import android.graphics.Color;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;

import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private int mCount = 0;
    private TextView mShowCount;
    private Button mButtonZero;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);
        mShowCount = (TextView) findViewById(R.id.show_count);
        mButtonZero = (Button) findViewById(R.id.button_zero);
    }

    public void showToast(View view) {
        Toast toast = Toast.makeText(this, R.string.button_label_toast,
                Toast.LENGTH_SHORT);
        toast.show();
    }

    public void countUp(View view) {
        mCount++;
        if (mShowCount != null) {
            mShowCount.setText(String.format(Locale.getDefault(), "%d", mCount));
        }

        // Requirement 7 & 8: Change color of the button clicked (Count button) using 'view' parameter
        if (mCount % 2 == 0) {
            view.setBackgroundColor(Color.MAGENTA);
        } else {
            view.setBackgroundColor(getResources().getColor(R.color.green));
        }

        // Requirement 9: Set zero button background to indicate it's active
        if (mButtonZero != null) {
            mButtonZero.setBackgroundColor(getResources().getColor(R.color.pink));
        }
    }

    public void zero(View view) {
        mCount = 0;
        if (mShowCount != null) {
            mShowCount.setText(String.format(Locale.getDefault(), "%d", mCount));
        }

        // Requirement 10: Set the Zero button color back to gray
        view.setBackgroundColor(getResources().getColor(R.color.zero_button_background));
    }
}
