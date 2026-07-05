package com.example.myapplication;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.NetworkInfo;
import android.os.Bundle;
import android.view.View;
import android.view.inputmethod.InputMethodManager;
import android.widget.EditText;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.loader.app.LoaderManager;
import androidx.loader.content.Loader;

import org.json.JSONArray;
import org.json.JSONObject;

public class MainActivity extends AppCompatActivity implements LoaderManager.LoaderCallbacks<String> {

    private EditText mBookInput;
    private TextView mTitleText;
    private TextView mAuthorText;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        mBookInput = findViewById(R.id.bookInput);
        mTitleText = findViewById(R.id.titleText);
        mAuthorText = findViewById(R.id.authorText);

        // Reconnect to loader if one exists
        if (LoaderManager.getInstance(this).getLoader(0) != null) {
            LoaderManager.getInstance(this).initLoader(0, null, this);
        }
    }

    /**
     * Handles the search button click.
     */
    public void searchBooks(View view) {
        String queryString = mBookInput.getText().toString();

        // Hide keyboard
        InputMethodManager inputManager = (InputMethodManager)
                getSystemService(Context.INPUT_METHOD_SERVICE);
        if (inputManager != null && getCurrentFocus() != null) {
            inputManager.hideSoftInputFromWindow(getCurrentFocus().getWindowToken(),
                    InputMethodManager.HIDE_NOT_ALWAYS);
        }

        // Check network connectivity
        ConnectivityManager connMgr = (ConnectivityManager)
                getSystemService(Context.CONNECTIVITY_SERVICE);
        NetworkInfo networkInfo = null;
        if (connMgr != null) {
            networkInfo = connMgr.getActiveNetworkInfo();
        }

        if (networkInfo != null && networkInfo.isConnected() && queryString.length() != 0) {
            Bundle queryBundle = new Bundle();
            queryBundle.putString("queryString", queryString);
            LoaderManager.getInstance(this).restartLoader(0, queryBundle, this);

            mAuthorText.setText("");
            mTitleText.setText(R.string.loading);
        } else {
            if (queryString.length() == 0) {
                mAuthorText.setText("");
                mTitleText.setText(R.string.no_search_term);
            } else {
                mAuthorText.setText("");
                mTitleText.setText(R.string.no_network);
            }
        }
    }

    /**
     * Handles the exit button click.
     */
    public void exitApp(View view) {
        finish();
    }

    @NonNull
    @Override
    public Loader<String> onCreateLoader(int id, @Nullable Bundle args) {
        String queryString = "";
        if (args != null) {
            queryString = args.getString("queryString");
        }
        return new BookLoader(this, queryString);
    }

    @Override
    public void onLoadFinished(@NonNull Loader<String> loader, String data) {
        try {
            if (data == null) {
                mTitleText.setText(R.string.no_results);
                mAuthorText.setText("");
                return;
            }

            JSONObject jsonObject = new JSONObject(data);

            // Preverimo Open Library strukturo (namesto "items" uporablja "docs")
            if (!jsonObject.has("docs")) {
                mTitleText.setText(R.string.no_results);
                mAuthorText.setText("");
                return;
            }
            JSONArray itemsArray = jsonObject.getJSONArray("docs");

            int i = 0;
            String title = null;
            String authors = null;

            while (i < itemsArray.length() && (authors == null || title == null)) {
                JSONObject book = itemsArray.getJSONObject(i);

                try {
                    // Open Library ima naslov neposredno v objektu
                    if (book.has("title")) {
                        title = book.getString("title");
                    }
                    
                    // Avtorji so v polju "author_name"
                    if (book.has("author_name")) {
                        JSONArray authorsArray = book.getJSONArray("author_name");
                        StringBuilder authorsList = new StringBuilder();
                        for (int j = 0; j < authorsArray.length(); j++) {
                            authorsList.append(authorsArray.getString(j));
                            if (j < authorsArray.length() - 1) {
                                authorsList.append(", ");
                            }
                        }
                        authors = authorsList.toString();
                    }
                } catch (Exception e) {
                    e.printStackTrace();
                }
                i++;
            }

            if (title != null && authors != null) {
                mTitleText.setText(title);
                mAuthorText.setText(authors);
            } else {
                mTitleText.setText(R.string.no_results);
                mAuthorText.setText("");
            }

        } catch (Exception e) {
            mTitleText.setText(R.string.no_results);
            mAuthorText.setText("");
            e.printStackTrace();
        }
    }

    @Override
    public void onLoaderReset(@NonNull Loader<String> loader) {
        // Not needed
    }
}
