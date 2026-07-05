package com.example.espresso;

import static androidx.test.espresso.Espresso.onView;
import static androidx.test.espresso.action.ViewActions.click;
import static androidx.test.espresso.assertion.ViewAssertions.matches;
import static androidx.test.espresso.contrib.RecyclerViewActions.actionOnItemAtPosition;
import static androidx.test.espresso.matcher.ViewMatchers.isDisplayed;
import static androidx.test.espresso.matcher.ViewMatchers.withId;
import static androidx.test.espresso.matcher.ViewMatchers.withText;
import static org.hamcrest.Matchers.allOf;

import android.view.View;
import android.view.ViewGroup;
import android.view.ViewParent;

import androidx.test.ext.junit.rules.ActivityScenarioRule;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.filters.LargeTest;

import org.hamcrest.Description;
import org.hamcrest.Matcher;
import org.hamcrest.TypeSafeMatcher;
import org.junit.Rule;
import org.junit.Test;
import org.junit.runner.RunWith;

@RunWith(AndroidJUnit4.class)
@LargeTest
public class RecyclerViewTest {

    @Rule
    public ActivityScenarioRule<RecyclerViewActivity> mActivityRule =
            new ActivityScenarioRule<>(RecyclerViewActivity.class);

    @Test
    public void recyclerViewTest() {
        // Scroll to position 15 and click the item.
        onView(withId(R.id.recyclerview))
                .perform(actionOnItemAtPosition(15, click()));

        // Check that the item text has changed to "Clicked! Word 15".
        // Note: We use a custom matcher 'childAtPosition' because the clicked item is inside the RecyclerView
        onView(allOf(withId(R.id.word), withText("Clicked! Word 15"),
                childAtPosition(
                        childAtPosition(
                                withId(R.id.recyclerview),
                                15 % 5), // This position can vary depending on layout, using a simpler check if possible
                        0),
                isDisplayed()))
                .check(matches(withText("Clicked! Word 15")));
    }

    // A slightly simpler version that finds the text directly might be more robust if IDs are unique
    @Test
    public void recyclerViewClickTest() {
        // Click on item at position 15
        onView(withId(R.id.recyclerview))
                .perform(actionOnItemAtPosition(15, click()));

        // Verify the text change
        onView(withText("Clicked! Word 15")).check(matches(isDisplayed()));
    }

    private static Matcher<View> childAtPosition(
            final Matcher<View> parentMatcher, final int position) {

        return new TypeSafeMatcher<View>() {
            @Override
            public void describeTo(Description description) {
                description.appendText("Child at position " + position + " in parent ");
                parentMatcher.describeTo(description);
            }

            @Override
            public boolean matchesSafely(View view) {
                ViewParent parent = view.getParent();
                return parent instanceof ViewGroup && parentMatcher.matches(parent)
                        && view.equals(((ViewGroup) parent).getChildAt(position));
            }
        };
    }
}
