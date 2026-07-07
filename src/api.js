const API_BASE = 'http://localhost:8000/api';

async function request(endpoint, options = {}) {
    const url = `${API_BASE}/${endpoint}`;
    const headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        ...options.headers,
    };

    if (localStorage.getItem('condo_token')) {
        headers['Authorization'] = `Bearer ${localStorage.getItem('condo_token')}`;
    }

    const config = {
        ...options,
        headers,
    };

    try {
        const response = await fetch(url, config);
        const data = await response.json();
        if (!response.ok) {
            throw new Error(data.message || 'Error en la petición al servidor');
        }
        return data;
    } catch (err) {
        console.error(`API Error in ${endpoint}:`, err);
        throw err;
    }
}

export const api = {
    login: (credentials) => request('login', { method: 'POST', body: JSON.stringify(credentials) }),
    getDashboardSummary: () => request('dashboard/summary'),
    
    // Residents
    getResidents: () => request('residents'),
    getResident: (id) => request(`residents/${id}`),
    createResident: (data) => request('residents', { method: 'POST', body: JSON.stringify(data) }),
    updateResident: (id, data) => request(`residents/${id}`, { method: 'PUT', body: JSON.stringify(data) }),
    deleteResident: (id) => request(`residents/${id}`, { method: 'DELETE' }),

    // Reservations
    getReservations: () => request('reservations'),
    createReservation: (data) => request('reservations', { method: 'POST', body: JSON.stringify(data) }),
    deleteReservation: (id) => request(`reservations/${id}`, { method: 'DELETE' }),

    // Payments
    getPayments: () => request('payments'),
    createPayment: (data) => request('payments', { method: 'POST', body: JSON.stringify(data) }),
    payPayment: (id) => request(`payments/${id}/pay`, { method: 'POST' }),
    deletePayment: (id) => request(`payments/${id}`, { method: 'DELETE' }),

    // Incidents
    getIncidents: () => request('incidents'),
    createIncident: (data) => request('incidents', { method: 'POST', body: JSON.stringify(data) }),
    updateIncidentStatus: (id, status) => request(`incidents/${id}/status`, { method: 'PUT', body: JSON.stringify({ status }) }),
    deleteIncident: (id) => request(`incidents/${id}`, { method: 'DELETE' })
};
