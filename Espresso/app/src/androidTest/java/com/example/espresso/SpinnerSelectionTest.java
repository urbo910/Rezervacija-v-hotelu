package com.example.espresso;

import androidx.test.core.app.ActivityScenario;
import androidx.test.ext.junit.rules.ActivityScenarioRule;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.filters.LargeTest;

import org.junit.Rule;
import org.junit.Test;
import org.junit.runner.RunWith;

import static androidx.test.espresso.Espresso.onData;
import static androidx.test.espresso.Espresso.onView;
import static androidx.test.espresso.action.ViewActions.click;
import static androidx.test.espresso.assertion.ViewAssertions.matches;
import static androidx.test.espresso.matcher.ViewMatchers.withId;
import static androidx.test.espresso.matcher.ViewMatchers.withText;
import static org.hamcrest.Matchers.allOf;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.instanceOf;
import static org.hamcrest.Matchers.is;

@RunWith(AndroidJUnit4.class)
@LargeTest
public class SpinnerSelectionTest {

    @Rule
    public ActivityScenarioRule<PhoneNumberSpinnerActivity> mActivityRule =
            new ActivityScenarioRule<>(PhoneNumberSpinnerActivity.class);

    @Test
    public void iterateSpinnerItems() {
        String[] myArray = {"Home", "Work", "Mobile", "Other"};

        int size = myArray.length;
        for (int i = 0; i < size; i++) {
            // Find the spinner and click on it.
            onView(withId(R.id.label_spinner)).perform(click());
            
            // Find the spinner item and click on it.
            onData(is(myArray[i])).perform(click());
            
            // Find the Submit button and click on it.
            onView(withId(R.id.button_main)).perform(click());
            
            // Find the text view and check that the spinner item is part of the string.
            onView(withId(R.id.text_phonelabel))
                    .check(matches(withText(containsString(myArray[i]))));
        }
    }
}
