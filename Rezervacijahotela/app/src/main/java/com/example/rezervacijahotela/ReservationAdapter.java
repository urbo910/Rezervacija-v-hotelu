package com.example.rezervacijahotela;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import java.util.List;

public class ReservationAdapter extends RecyclerView.Adapter<ReservationAdapter.ReservationViewHolder> {

    private List<Reservation> reservations;
    private OnReservationActionListener listener;

    public interface OnReservationActionListener {
        void onCancel(Reservation reservation);
    }

    public ReservationAdapter(List<Reservation> reservations, OnReservationActionListener listener) {
        this.reservations = reservations;
        this.listener = listener;
    }

    public void updateData(List<Reservation> newReservations) {
        this.reservations = newReservations;
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public ReservationViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_reservation, parent, false);
        return new ReservationViewHolder(view);
    }

    @Override
    public void onBindViewHolder(@NonNull ReservationViewHolder holder, int position) {
        Reservation res = reservations.get(position);
        holder.tvGuest.setText(holder.itemView.getContext().getString(R.string.guest_name) + ": " + res.getGuestName());
        holder.tvRoom.setText(holder.itemView.getContext().getString(R.string.room_number) + ": " + res.getRoomNumber());
        holder.tvDates.setText(res.getCheckInDate() + " - " + res.getCheckOutDate());
        
        if ("Active".equals(res.getReservationStatus())) {
            holder.tvStatus.setText(R.string.reserved);
            holder.tvStatus.setTextColor(holder.itemView.getContext().getResources().getColor(R.color.status_reserved));
        } else {
            holder.tvStatus.setText(res.getReservationStatus());
        }

        holder.btnCancel.setOnClickListener(v -> listener.onCancel(res));
    }

    @Override
    public int getItemCount() {
        return reservations.size();
    }

    static class ReservationViewHolder extends RecyclerView.ViewHolder {
        TextView tvGuest, tvRoom, tvDates, tvStatus;
        Button btnCancel;

        public ReservationViewHolder(@NonNull View itemView) {
            super(itemView);
            tvGuest = itemView.findViewById(R.id.tvHistoryGuest);
            tvRoom = itemView.findViewById(R.id.tvHistoryRoom);
            tvDates = itemView.findViewById(R.id.tvHistoryDates);
            tvStatus = itemView.findViewById(R.id.tvHistoryStatus);
            btnCancel = itemView.findViewById(R.id.btnCancelReservation);
        }
    }
}
