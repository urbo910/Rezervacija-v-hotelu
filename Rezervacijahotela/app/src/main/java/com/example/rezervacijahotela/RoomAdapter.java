package com.example.rezervacijahotela;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import java.util.List;

/**
 * Adapter za prikaz seznama sob v RecyclerView.
 * Povezuje podatke o sobah z grafičnim vmesnikom (XML).
 */
public class RoomAdapter extends RecyclerView.Adapter<RoomAdapter.RoomViewHolder> {

    private List<Room> rooms; // Seznam objektov tipa Room
    private final OnRoomActionListener listener; // Poslušalec za klik na gumbe
    private final String userRole; // Vloga uporabnika (admin ali user)

    // Vmesnik, ki definira akcije, ki se lahko zgodijo v seznamu
    public interface OnRoomActionListener {
        void onReserve(Room room);
        void onEdit(Room room);
        void onDelete(Room room);
    }

    // Konstruktor adapterja
    public RoomAdapter(List<Room> rooms, String userRole, OnRoomActionListener listener) {
        this.rooms = rooms;
        this.userRole = userRole;
        this.listener = listener;
    }

    // Pomožna metoda za osvežitev seznama z novimi podatki
    public void updateData(List<Room> newRooms) {
        this.rooms = newRooms;
        notifyDataSetChanged(); // Pove seznamu, naj se ponovno izriše
    }

    @NonNull
    @Override
    public RoomViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        // "Napihne" (inflate) XML datoteko item_room v View objekt
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_room, parent, false);
        return new RoomViewHolder(view);
    }

    @Override
    public void onBindViewHolder(@NonNull RoomViewHolder holder, int position) {
        // Pridobi podatke za trenutno vrstico
        Room room = rooms.get(position);
        
        // Nastavi besedilo za številko in tip sobe
        holder.tvRoomNumber.setText(room.getRoomNumber());
        holder.tvRoomType.setText(room.getRoomType());
        
        // Pridobi formatiran niz za ceno iz virov (strings.xml)
        String priceText = holder.itemView.getContext().getString(R.string.price_info_format, room.getPrice());
        holder.tvPrice.setText(priceText);
        
        // Logika za prikaz statusa (Na voljo / Rezervirano)
        if ("Available".equals(room.getStatus())) {
            holder.tvStatus.setText(R.string.available);
            // Nastavi zeleno barvo za prosto sobo
            holder.tvStatus.setTextColor(ContextCompat.getColor(holder.itemView.getContext(), R.color.status_available));
        } else {
            holder.tvStatus.setText(R.string.reserved);
            // Nastavi rdečo barvo za zasedeno sobo
            holder.tvStatus.setTextColor(ContextCompat.getColor(holder.itemView.getContext(), R.color.status_reserved));
        }

        // Ko uporabnik klikne "Rezerviraj", pokličemo metodo iz vmesnika
        holder.btnReserve.setOnClickListener(v -> listener.onReserve(room));
        
        // Če je uporabnik admin, pokažemo gumba za urejanje in brisanje
        if ("admin".equals(userRole)) {
            holder.btnEdit.setVisibility(View.VISIBLE);
            holder.btnDelete.setVisibility(View.VISIBLE);
            holder.btnEdit.setOnClickListener(v -> listener.onEdit(room));
            holder.btnDelete.setOnClickListener(v -> listener.onDelete(room));
        } else {
            // Če ni admin, gumba popolnoma skrijemo
            holder.btnEdit.setVisibility(View.GONE);
            holder.btnDelete.setVisibility(View.GONE);
        }
    }

    @Override
    public int getItemCount() {
        // Pove, koliko elementov je v seznamu
        return rooms.size();
    }

    /**
     * ViewHolder razred drži reference na grafične elemente v vrstici.
     * Uporaba 'final' zagotavlja, da se reference ne spreminjajo.
     */
    public static class RoomViewHolder extends RecyclerView.ViewHolder {
        final TextView tvRoomNumber;
        final TextView tvRoomType;
        final TextView tvPrice;
        final TextView tvStatus;
        final Button btnReserve;
        final Button btnEdit;
        final Button btnDelete;

        public RoomViewHolder(@NonNull View itemView) {
            super(itemView);
            // Povezava spremenljivk z ID-ji v XML datoteki
            tvRoomNumber = itemView.findViewById(R.id.tvRoomNumber);
            tvRoomType = itemView.findViewById(R.id.tvRoomType);
            tvPrice = itemView.findViewById(R.id.tvPrice);
            tvStatus = itemView.findViewById(R.id.tvStatus);
            btnReserve = itemView.findViewById(R.id.btnReserve);
            btnEdit = itemView.findViewById(R.id.btnEdit);
            btnDelete = itemView.findViewById(R.id.btnDelete);
        }
    }
}
