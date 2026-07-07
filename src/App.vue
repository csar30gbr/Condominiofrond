<script setup>
import { ref, onMounted, computed } from 'vue'
import { api } from './api.js'

// Estado de Autenticación
const isAuthenticated = ref(false)
const currentUser = ref(null)
const loginForm = ref({ email: 'admin@condoapp.com', password: 'password' })

// Estado de Tab y Carga
const currentTab = ref('dashboard')
const loading = ref(false)

// Estado de Datos
const dashboardData = ref({
  metrics: { total_residents: 124, active_reservations: 8, pending_payments: 15, active_incidents: 3 },
  recent_activities: [],
  upcoming_reservations: []
})
const residents = ref([])
const reservations = ref([])
const payments = ref([])
const incidents = ref([])

// Notificaciones (Toasts)
const toast = ref({ show: false, message: '', type: 'success' })
function showToast(msg, type = 'success') {
  toast.value.message = msg
  toast.value.type = type
  toast.value.show = true
  setTimeout(() => {
    toast.value.show = false
  }, 4000)
}

// Búsquedas y Filtros
const searchResidentQuery = ref('')
const filterResidentStatus = ref('')
const searchPaymentQuery = ref('')
const filterPaymentStatus = ref('')
const filterIncidentStatus = ref('')

// Filtrado de Residentes (Imágenes 3)
const filteredResidents = computed(() => {
  return residents.value.filter(r => {
    const matchesSearch = r.name.toLowerCase().includes(searchResidentQuery.value.toLowerCase()) || 
                          r.unit.toLowerCase().includes(searchResidentQuery.value.toLowerCase())
    const matchesStatus = !filterResidentStatus.value || r.status === filterResidentStatus.value
    return matchesSearch && matchesStatus
  })
})

// Filtrado de Pagos
const filteredPayments = computed(() => {
  return payments.value.filter(p => {
    const residentName = p.resident ? p.resident.name.toLowerCase() : ''
    const matchesSearch = residentName.includes(searchPaymentQuery.value.toLowerCase()) || 
                          p.concept.toLowerCase().includes(searchPaymentQuery.value.toLowerCase())
    const matchesStatus = !filterPaymentStatus.value || p.status === filterPaymentStatus.value
    return matchesSearch && matchesStatus
  })
})

// Modales (Creación / Edición)
const showResidentModal = ref(false)
const editingResident = ref(null)
const residentForm = ref({
  name: '',
  unit: '',
  email: '',
  phone: '',
  status: 'Activo'
})

const showReservationModal = ref(false)
const reservationForm = ref({
  resident_id: '',
  amenity: 'Salón de Fiestas',
  date: '',
  time: '18:00',
  status: 'Confirmada'
})

const showPaymentModal = ref(false)
const paymentForm = ref({
  resident_id: '',
  amount: 1500.00,
  concept: 'Cuota Mantenimiento Mayo 2026',
  status: 'Pendiente',
  due_date: ''
})

const showIncidentModal = ref(false)
const incidentForm = ref({
  title: '',
  description: '',
  resident_id: '',
  status: 'Abierta',
  priority: 'Media'
})

// Acciones de Autenticación
async function handleLogin() {
  try {
    const res = await api.login(loginForm.value)
    if (res.success) {
      localStorage.setItem('condo_token', res.token)
      localStorage.setItem('condo_user', JSON.stringify(res.user))
      currentUser.value = res.user
      isAuthenticated.value = true
      showToast('Inicio de sesión exitoso')
      refreshAll()
    }
  } catch (err) {
    showToast(err.message || 'Error al iniciar sesión', 'error')
  }
}

function handleLogout() {
  localStorage.removeItem('condo_token')
  localStorage.removeItem('condo_user')
  currentUser.value = null
  isAuthenticated.value = false
  showToast('Sesión cerrada correctamente')
}

// Cargar Datos
async function loadDashboard() {
  loading.value = true
  try {
    const data = await api.getDashboardSummary()
    dashboardData.value = data
  } catch (err) {
    showToast('Error al cargar datos del panel', 'error')
  } finally {
    loading.value = false
  }
}

async function loadResidents() {
  try {
    residents.value = await api.getResidents()
  } catch (err) {
    showToast('Error al cargar residentes', 'error')
  }
}

async function loadReservations() {
  try {
    reservations.value = await api.getReservations()
  } catch (err) {
    showToast('Error al cargar reservas', 'error')
  }
}

async function loadPayments() {
  try {
    payments.value = await api.getPayments()
  } catch (err) {
    showToast('Error al cargar pagos', 'error')
  }
}

async function loadIncidents() {
  try {
    incidents.value = await api.getIncidents()
  } catch (err) {
    showToast('Error al cargar incidencias', 'error')
  }
}

function refreshAll() {
  if (!isAuthenticated.value) return
  loadDashboard()
  loadResidents()
  loadReservations()
  loadPayments()
  loadIncidents()
}

// Inicializar
onMounted(() => {
  const token = localStorage.getItem('condo_token')
  const user = localStorage.getItem('condo_user')
  if (token && user) {
    currentUser.value = JSON.parse(user)
    isAuthenticated.value = true
    refreshAll()
  }
})

// Acciones Residentes
function openAddResident() {
  editingResident.value = null
  residentForm.value = { name: '', unit: '', email: '', phone: '', status: 'Activo' }
  showResidentModal.value = true
}

function openEditResident(res) {
  editingResident.value = res
  residentForm.value = { ...res }
  showResidentModal.value = true
}

async function saveResident() {
  try {
    if (editingResident.value) {
      await api.updateResident(editingResident.value.id, residentForm.value)
      showToast('Residente actualizado correctamente')
    } else {
      await api.createResident(residentForm.value)
      showToast('Residente agregado correctamente')
    }
    showResidentModal.value = false
    loadResidents()
    loadDashboard()
  } catch (err) {
    showToast(err.message || 'Error al guardar residente', 'error')
  }
}

async function deleteResident(id) {
  if (!confirm('¿Está seguro de eliminar este residente? Se eliminarán todas sus reservas y pagos asociados.')) return
  try {
    await api.deleteResident(id)
    showToast('Residente eliminado correctamente')
    loadResidents()
    refreshAll()
  } catch (err) {
    showToast(err.message || 'No se pudo eliminar el residente', 'error')
  }
}

// Acciones Reservas
function openAddReservation() {
  reservationForm.value = {
    resident_id: residents.value[0]?.id || '',
    amenity: 'Salón de Fiestas',
    date: new Date().toISOString().split('T')[0],
    time: '18:00',
    status: 'Confirmada'
  }
  showReservationModal.value = true
}

async function saveReservation() {
  try {
    await api.createReservation(reservationForm.value)
    showToast('Reserva confirmada con éxito')
    showReservationModal.value = false
    refreshAll()
  } catch (err) {
    showToast(err.message || 'Error al crear la reserva', 'error')
  }
}

async function deleteReservation(id) {
  if (!confirm('¿Está seguro de cancelar esta reserva?')) return
  try {
    await api.deleteReservation(id)
    showToast('Reserva cancelada correctamente')
    refreshAll()
  } catch (err) {
    showToast('No se pudo cancelar la reserva', 'error')
  }
}

// Acciones Pagos
function openAddPayment() {
  paymentForm.value = {
    resident_id: residents.value[0]?.id || '',
    amount: 1500.00,
    concept: 'Cuota Mantenimiento Mayo 2026',
    status: 'Pendiente',
    due_date: new Date().toISOString().split('T')[0]
  }
  showPaymentModal.value = true
}

async function savePayment() {
  try {
    await api.createPayment(paymentForm.value)
    showToast('Cargo de pago registrado correctamente')
    showPaymentModal.value = false
    refreshAll()
  } catch (err) {
    showToast(err.message || 'Error al registrar pago', 'error')
  }
}

async function payPayment(id) {
  try {
    await api.payPayment(id)
    showToast('Pago registrado correctamente')
    refreshAll()
  } catch (err) {
    showToast(err.message || 'Error al procesar pago', 'error')
  }
}

// Acciones Incidencias
function openAddIncident() {
  incidentForm.value = {
    title: '',
    description: '',
    resident_id: residents.value[0]?.id || '',
    status: 'Abierta',
    priority: 'Media'
  }
  showIncidentModal.value = true
}

async function saveIncident() {
  try {
    await api.createIncident(incidentForm.value)
    showToast('Incidencia reportada con éxito')
    showIncidentModal.value = false
    refreshAll()
  } catch (err) {
    showToast(err.message || 'Error al registrar incidencia', 'error')
  }
}

async function updateIncidentStatus(id, status) {
  try {
    await api.updateIncidentStatus(id, status)
    showToast('Estado de incidencia actualizado')
    refreshAll()
  } catch (err) {
    showToast('Error al actualizar estado', 'error')
  }
}

// Auxiliares
function formatDate(dateStr) {
  if (!dateStr) return '-'
  // dateStr format can be YYYY-MM-DD
  const parts = dateStr.split('-')
  if (parts.length === 3) {
    return `${parts[2]}/${parts[1]}/${parts[0]}`
  }
  const date = new Date(dateStr)
  return date.toLocaleDateString('es-ES', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
  })
}

function formatCurrency(val) {
  return new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN' }).format(val)
}
</script>

<template>
  <div>
    <!-- Toasts de Notificación -->
    <div class="toast-container" v-if="toast.show">
      <div :class="['toast', toast.type === 'error' ? 'toast-error' : 'toast-success']">
        <span v-if="toast.type === 'error'">⚠️</span>
        <span v-else>✅</span>
        <span>{{ toast.message }}</span>
      </div>
    </div>

    <!-- PANTALLA 1: INICIO DE SESIÓN (MOCK/REAL COMPATIBLE CON FIGMA - IMAGEN 1) -->
    <div class="login-wrapper" v-if="!isAuthenticated">
      <div class="login-card">
        <div class="login-logo">
          <!-- Edificio Icono SVG -->
          <svg viewBox="0 0 24 24">
            <path d="M19 2H9c-1.1 0-2 .9-2 2v3H3c-1.1 0-2 .9-2 2v11c0 1.1 0 2 .9 2H23c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zM9 4h3v2H9V4zm0 4h3v2H9V8zm0 4h3v2H9v-2zm0 4h3v2H9v-2zM5 9h2v2H5V9zm0 4h2v2H5v-2zm0 4h2v2H5v-2zm17 2H14v-2h2v-2h-2v-2h2v-2h-2v-2h2v-2h-2V6h2v-2h-2V4h9v15z"/>
          </svg>
        </div>
        <h1 class="login-title">CondoApp</h1>
        <p class="login-subtitle">Sistema de Gestión de Condominio</p>
        
        <form @submit.prevent="handleLogin">
          <div class="form-group">
            <label>Correo Electrónico</label>
            <div class="input-container input-with-icon">
              <span class="input-icon">✉️</span>
              <input type="email" class="form-control" placeholder="tu@correo.com" required v-model="loginForm.email">
            </div>
          </div>
          
          <div class="form-group">
            <label>Contraseña</label>
            <div class="input-container input-with-icon">
              <span class="input-icon">🔒</span>
              <input type="password" class="form-control" placeholder="••••••••" required v-model="loginForm.password">
            </div>
          </div>
          
          <a href="#" class="login-forgot">¿Olvidaste tu contraseña?</a>
          
          <button type="submit" class="btn btn-primary" style="width: 100%; padding: 12px; border-radius: 8px; font-size: 15px">
            Iniciar Sesión
          </button>
        </form>
        
        <p class="login-demo-text">Usuario demo: cualquier correo y contraseña</p>
      </div>
    </div>

    <!-- PANTALLA 2: CONTENEDOR PRINCIPAL CONDOAPP -->
    <div class="app-container" v-else>
      <!-- Sidebar Lateral (Imagen 2/3) -->
      <aside class="sidebar">
        <div class="brand">
          <div style="background-color: var(--primary); color: #fff; width: 32px; height: 32px; border-radius: 8px; display: flex; align-items: center; justify-content: center; font-weight: 700; font-size: 16px">C</div>
          <span class="brand-name">CondoApp</span>
        </div>
        
        <nav class="nav-menu">
          <a :class="['nav-item', currentTab === 'dashboard' ? 'active' : '']" @click="currentTab = 'dashboard'">
            <span style="font-size: 16px">🏠</span> Inicio
          </a>
          <a :class="['nav-item', currentTab === 'residents' ? 'active' : '']" @click="currentTab = 'residents'">
            <span style="font-size: 16px">👥</span> Residentes
          </a>
          <a :class="['nav-item', currentTab === 'reservations' ? 'active' : '']" @click="currentTab = 'reservations'">
            <span style="font-size: 16px">📅</span> Reservas
          </a>
          <a :class="['nav-item', currentTab === 'payments' ? 'active' : '']" @click="currentTab = 'payments'">
            <span style="font-size: 16px">💳</span> Pagos
          </a>
          <a :class="['nav-item', currentTab === 'incidents' ? 'active' : '']" @click="currentTab = 'incidents'">
            <span style="font-size: 16px">💬</span> Incidencias / Chat
          </a>
        </nav>
        
        <div class="sidebar-footer">
          <p>CondoApp v1.0.0</p>
          <button class="btn btn-secondary btn-sm" style="margin-top: 10px; width: 100%" @click="handleLogout">
            Cerrar Sesión
          </button>
        </div>
      </aside>

      <!-- Main Layout Wrapper -->
      <div class="main-wrapper">
        <!-- Navbar Superior (Imagen 2) -->
        <header class="navbar">
          <div class="navbar-left">
            <span style="font-size: 20px; cursor: pointer; color: #475569">☰</span>
            <span class="navbar-title">Sistema de Condominio</span>
          </div>
          
          <div class="navbar-right">
            <!-- Campana con contador de Notificaciones -->
            <button class="nav-icon-btn">
              <span>🔔</span>
              <span class="nav-icon-badge">2</span>
            </button>
            
            <div class="user-profile" @click="handleLogout" title="Cerrar sesión">
              <span style="font-size: 14.5px; font-weight: 500; color: #475569">{{ currentUser ? currentUser.name : 'Administrador' }}</span>
              <div class="user-avatar">
                {{ currentUser ? currentUser.name.charAt(0) : 'A' }}
              </div>
            </div>
          </div>
        </header>

        <!-- Contenido Específico -->
        <main class="main-content">
          <!-- CABECERA DE TAB -->
          <div class="page-title">
            <h1 v-if="currentTab === 'dashboard'">Bienvenido</h1>
            <h1 v-else-if="currentTab === 'residents'">Residentes</h1>
            <h1 v-else-if="currentTab === 'reservations'">Reservas de Amenidades</h1>
            <h1 v-else-if="currentTab === 'payments'">Administración de Pagos</h1>
            <h1 v-else-if="currentTab === 'incidents'">Bitácora de Incidencias</h1>
            
            <p v-if="currentTab === 'dashboard'">Panel de control del condominio</p>
            <p v-else-if="currentTab === 'residents'">Gestiona la información de los residentes</p>
            <p v-else-if="currentTab === 'reservations'">Controla el acceso y apartado de las áreas comunes</p>
            <p v-else-if="currentTab === 'payments'">Seguimiento mensual de mantenimiento y otros conceptos</p>
            <p v-else-if="currentTab === 'incidents'">Reportes de fallas o problemas de la comunidad</p>
          </div>

          <!-- SECCIÓN: INICIO (DASHBOARD - IMAGEN 2 / 5) -->
          <div v-if="currentTab === 'dashboard'" style="display: flex; flex-direction: column; gap: 28px;">
            <!-- Grid de 4 tarjetas KPI -->
            <section class="metrics-grid">
              <div class="metric-card">
                <div class="metric-info">
                  <h3>Total Residentes</h3>
                  <div class="metric-value">{{ dashboardData.metrics.total_residents }}</div>
                </div>
                <div class="metric-icon blue">👥</div>
              </div>
              <div class="metric-card">
                <div class="metric-info">
                  <h3>Reservas Activas</h3>
                  <div class="metric-value">{{ dashboardData.metrics.active_reservations }}</div>
                </div>
                <div class="metric-icon green">📅</div>
              </div>
              <div class="metric-card">
                <div class="metric-info">
                  <h3>Pagos Pendientes</h3>
                  <div class="metric-value">{{ dashboardData.metrics.pending_payments }}</div>
                </div>
                <div class="metric-icon yellow">💳</div>
              </div>
              <div class="metric-card">
                <div class="metric-info">
                  <h3>Incidencias</h3>
                  <div class="metric-value">{{ dashboardData.metrics.active_incidents }}</div>
                </div>
                <div class="metric-icon red">⚠️</div>
              </div>
            </section>

            <!-- Listas del Dashboard (Imagen 5) -->
            <div class="dashboard-grid">
              <!-- Actividad Reciente -->
              <div class="panel">
                <div class="panel-header">
                  <h2 class="panel-title">Actividad Reciente</h2>
                </div>
                <div class="timeline-list">
                  <div class="timeline-item" v-for="act in dashboardData.recent_activities" :key="act.id">
                    <div class="timeline-content">
                      <span class="timeline-title">{{ act.description }}</span>
                      <span class="timeline-desc">{{ act.details }}</span>
                    </div>
                    <span class="timeline-time">{{ act.time_ago }}</span>
                  </div>
                  <div class="timeline-item" v-if="dashboardData.recent_activities.length === 0" style="justify-content: center">
                    <span style="color: var(--text-muted)">No hay actividades recientes registradas.</span>
                  </div>
                </div>
              </div>

              <!-- Próximas Reservas -->
              <div class="panel">
                <div class="panel-header">
                  <h2 class="panel-title">Próximas Reservas</h2>
                  <button class="btn btn-secondary btn-sm" @click="currentTab = 'reservations'">Ver reservas</button>
                </div>
                <div class="timeline-list">
                  <div class="timeline-item" v-for="res in dashboardData.upcoming_reservations" :key="res.id">
                    <div class="timeline-content">
                      <span class="timeline-title" style="color: var(--primary)">{{ res.amenity }}</span>
                      <span class="timeline-desc">{{ res.resident_name || 'Residente' }}</span>
                    </div>
                    <span class="timeline-time" style="font-weight: 500">{{ formatDate(res.date) }}, {{ res.time }}</span>
                  </div>
                  <div class="timeline-item" v-if="dashboardData.upcoming_reservations.length === 0" style="justify-content: center">
                    <span style="color: var(--text-muted)">No hay próximas reservas registradas.</span>
                  </div>
                </div>
              </div>
            </div>
          </div>

          <!-- SECCIÓN: RESIDENTES (IMAGEN 3) -->
          <div v-if="currentTab === 'residents'" class="panel">
            <div class="filter-row">
              <div class="input-container filter-input input-with-icon">
                <span class="input-icon">🔍</span>
                <input type="text" class="form-control" placeholder="Buscar por nombre o unidad..." v-model="searchResidentQuery">
              </div>
              
              <button class="btn btn-primary" @click="openAddResident">
                <span style="font-weight: bold; font-size: 16px">+</span> Agregar Residente
              </button>
            </div>

            <div class="table-container">
              <table class="wms-table">
                <thead>
                  <tr>
                    <th>Nombre</th>
                    <th>Unidad</th>
                    <th>Email</th>
                    <th>Teléfono</th>
                    <th>Estado</th>
                    <th>Acciones</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="res in filteredResidents" :key="res.id">
                    <td style="font-weight: 600">{{ res.name }}</td>
                    <td>{{ res.unit }}</td>
                    <td>{{ res.email }}</td>
                    <td>{{ res.phone }}</td>
                    <td>
                      <span :class="['badge', res.status === 'Activo' ? 'badge-success' : 'badge-danger']">
                        {{ res.status }}
                      </span>
                    </td>
                    <td>
                      <div style="display: flex; gap: 8px">
                        <!-- Editar / Eliminar iconos de acción -->
                        <button class="btn btn-secondary btn-sm" @click="openEditResident(res)">✏️</button>
                        <button class="btn btn-danger btn-sm" @click="deleteResident(res.id)">🗑️</button>
                      </div>
                    </td>
                  </tr>
                  <tr v-if="filteredResidents.length === 0">
                    <td colspan="6" style="text-align: center; color: var(--text-muted); padding: 30px">
                      No se encontraron residentes con los criterios de búsqueda.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

          <!-- SECCIÓN: RESERVAS -->
          <div v-if="currentTab === 'reservations'" class="panel">
            <div class="filter-row">
              <h2 class="panel-title" style="margin: 0">Bitácora General de Reservaciones</h2>
              <button class="btn btn-primary" style="margin-left: auto" @click="openAddReservation">
                Reservar Área Común
              </button>
            </div>

            <div class="table-container">
              <table class="wms-table">
                <thead>
                  <tr>
                    <th>Residente</th>
                    <th>Amenidad / Área</th>
                    <th>Fecha</th>
                    <th>Hora</th>
                    <th>Estado</th>
                    <th>Acciones</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="res in reservations" :key="res.id">
                    <td style="font-weight: 600">{{ res.resident_name }}</td>
                    <td style="color: var(--primary); font-weight: 500">{{ res.amenity }}</td>
                    <td>{{ formatDate(res.date) }}</td>
                    <td>{{ res.time }}</td>
                    <td>
                      <span :class="['badge', res.status === 'Confirmada' ? 'badge-success' : 'badge-warning']">
                        {{ res.status }}
                      </span>
                    </td>
                    <td>
                      <button class="btn btn-danger btn-sm" @click="deleteReservation(res.id)">Cancelar</button>
                    </td>
                  </tr>
                  <tr v-if="reservations.length === 0">
                    <td colspan="6" style="text-align: center; color: var(--text-muted); padding: 30px">
                      No hay reservaciones registradas.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

          <!-- SECCIÓN: PAGOS -->
          <div v-if="currentTab === 'payments'" class="panel">
            <div class="filter-row">
              <div class="input-container filter-input input-with-icon">
                <span class="input-icon">🔍</span>
                <input type="text" class="form-control" placeholder="Buscar por concepto o residente..." v-model="searchPaymentQuery">
              </div>
              <select class="form-control" style="width: 200px" v-model="filterPaymentStatus">
                <option value="">Todos los Estados</option>
                <option value="Pagado">Pagados</option>
                <option value="Pendiente">Pendientes</option>
                <option value="Vencido">Vencidos</option>
              </select>
              <button class="btn btn-primary" @click="openAddPayment">Registrar Cargo</button>
            </div>

            <div class="table-container">
              <table class="wms-table">
                <thead>
                  <tr>
                    <th>Residente</th>
                    <th>Concepto</th>
                    <th>Monto</th>
                    <th>Fecha Vencimiento</th>
                    <th>Estado</th>
                    <th>Acciones</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="p in filteredPayments" :key="p.id">
                    <td style="font-weight: 600">{{ p.resident ? p.resident.name : 'Desconocido' }} ({{ p.resident ? p.resident.unit : '-' }})</td>
                    <td>{{ p.concept }}</td>
                    <td style="font-weight: 600">{{ formatCurrency(p.amount) }}</td>
                    <td>{{ formatDate(p.due_date) }}</td>
                    <td>
                      <span :class="['badge', p.status === 'Pagado' ? 'badge-success' : (p.status === 'Vencido' ? 'badge-danger' : 'badge-warning')]">
                        {{ p.status }}
                      </span>
                    </td>
                    <td>
                      <button v-if="p.status !== 'Pagado'" class="btn btn-primary btn-sm" @click="payPayment(p.id)">Registrar Pago</button>
                      <span v-else style="color: var(--success); font-size: 13px; font-weight: 500">Completado el {{ formatDate(p.paid_date) }}</span>
                    </td>
                  </tr>
                  <tr v-if="filteredPayments.length === 0">
                    <td colspan="6" style="text-align: center; color: var(--text-muted); padding: 30px">
                      No hay cargos o pagos con los criterios seleccionados.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

          <!-- SECCIÓN: INCIDENCIAS -->
          <div v-if="currentTab === 'incidents'" class="panel">
            <div class="filter-row">
              <h2 class="panel-title" style="margin: 0">Reportes de la Comunidad</h2>
              <button class="btn btn-primary" style="margin-left: auto" @click="openAddIncident">Crear Reporte</button>
            </div>

            <div class="table-container">
              <table class="wms-table">
                <thead>
                  <tr>
                    <th>Incidencia / Título</th>
                    <th>Detalle</th>
                    <th>Reportado Por</th>
                    <th>Prioridad</th>
                    <th>Estado</th>
                    <th>Acciones</th>
                  </tr>
                </thead>
                <tbody>
                  <tr v-for="inc in incidents" :key="inc.id">
                    <td style="font-weight: 600">{{ inc.title }}</td>
                    <td style="max-width: 250px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; opacity: 0.8">{{ inc.description || '-' }}</td>
                    <td>{{ inc.resident ? inc.resident.name : 'Administración' }} ({{ inc.resident ? inc.resident.unit : '-' }})</td>
                    <td>
                      <span :class="['badge', inc.priority === 'Alta' ? 'badge-danger' : (inc.priority === 'Media' ? 'badge-warning' : 'badge-info')]">
                        {{ inc.priority }}
                      </span>
                    </td>
                    <td>
                      <span :class="['badge', inc.status === 'Resuelta' ? 'badge-success' : (inc.status === 'En Proceso' ? 'badge-warning' : 'badge-danger')]">
                        {{ inc.status }}
                      </span>
                    </td>
                    <td>
                      <div style="display: flex; gap: 8px">
                        <button v-if="inc.status === 'Abierta'" class="btn btn-secondary btn-sm" @click="updateIncidentStatus(inc.id, 'En Proceso')">Iniciar</button>
                        <button v-if="inc.status !== 'Resuelta'" class="btn btn-primary btn-sm" @click="updateIncidentStatus(inc.id, 'Resuelta')">Resolver</button>
                        <span v-else style="color: var(--success); font-weight: 500">Resuelto</span>
                      </div>
                    </td>
                  </tr>
                  <tr v-if="incidents.length === 0">
                    <td colspan="6" style="text-align: center; color: var(--text-muted); padding: 30px">
                      No hay incidencias registradas.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </main>
      </div>
    </div>

    <!-- MODAL: AGREGAR RESIDENTE (FIGMA - IMAGEN 4) -->
    <div class="modal-overlay" v-if="showResidentModal">
      <div class="modal-content">
        <button class="modal-close" @click="showResidentModal = false">×</button>
        <h2 class="modal-title">{{ editingResident ? 'Editar Residente' : 'Agregar Residente' }}</h2>
        <p class="modal-subtitle">Ingresa los datos del {{ editingResident ? 'residente seleccionado' : 'nuevo residente' }}</p>
        
        <form @submit.prevent="saveResident">
          <div class="form-group">
            <label>Nombre Completo</label>
            <input type="text" class="form-control" required placeholder="Ej: Juan Pérez" v-model="residentForm.name">
          </div>
          <div class="form-group">
            <label>Unidad</label>
            <input type="text" class="form-control" required placeholder="A-101" v-model="residentForm.unit">
          </div>
          <div class="form-group">
            <label>Email</label>
            <input type="email" class="form-control" required placeholder="juan@email.com" v-model="residentForm.email">
          </div>
          <div class="form-group">
            <label>Teléfono</label>
            <input type="text" class="form-control" placeholder="555-0000" v-model="residentForm.phone">
          </div>
          <div class="form-group" v-if="editingResident">
            <label>Estado</label>
            <select class="form-control" v-model="residentForm.status">
              <option value="Activo">Activo</option>
              <option value="Inactivo">Inactivo</option>
            </select>
          </div>
          
          <div class="modal-footer">
            <button type="button" class="btn btn-secondary" @click="showResidentModal = false">Cancelar</button>
            <button type="submit" class="btn btn-primary">{{ editingResident ? 'Guardar Cambios' : 'Agregar' }}</button>
          </div>
        </form>
      </div>
    </div>

    <!-- MODAL: REGISTRAR RESERVA -->
    <div class="modal-overlay" v-if="showReservationModal">
      <div class="modal-content">
        <button class="modal-close" @click="showReservationModal = false">×</button>
        <h2 class="modal-title">Reservar Área Común</h2>
        <p class="modal-subtitle">Asigna un área y fecha para el residente</p>
        
        <form @submit.prevent="saveReservation">
          <div class="form-group">
            <label>Residente</label>
            <select class="form-control" required v-model="reservationForm.resident_id">
              <option v-for="res in residents" :key="res.id" :value="res.id">{{ res.name }} (Unidad: {{ res.unit }})</option>
            </select>
          </div>
          <div class="form-group">
            <label>Amenidad / Área Común</label>
            <select class="form-control" required v-model="reservationForm.amenity">
              <option value="Salón de Fiestas">Salón de Fiestas</option>
              <option value="Cancha de Tenis">Cancha de Tenis</option>
              <option value="Piscina">Piscina</option>
              <option value="Gimnasio">Gimnasio</option>
              <option value="Asadores">Área de Asadores</option>
            </select>
          </div>
          <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 16px">
            <div class="form-group">
              <label>Fecha</label>
              <input type="date" class="form-control" required v-model="reservationForm.date">
            </div>
            <div class="form-group">
              <label>Hora</label>
              <input type="text" class="form-control" required placeholder="Ej: 18:00" v-model="reservationForm.time">
            </div>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn btn-secondary" @click="showReservationModal = false">Cancelar</button>
            <button type="submit" class="btn btn-primary">Confirmar Reserva</button>
          </div>
        </form>
      </div>
    </div>

    <!-- MODAL: REGISTRAR CARGO (PAGO) -->
    <div class="modal-overlay" v-if="showPaymentModal">
      <div class="modal-content">
        <button class="modal-close" @click="showPaymentModal = false">×</button>
        <h2 class="modal-title">Registrar Cargo de Pago</h2>
        <p class="modal-subtitle">Asigna un cargo mensual o extraordinario a un residente</p>
        
        <form @submit.prevent="savePayment">
          <div class="form-group">
            <label>Residente</label>
            <select class="form-control" required v-model="paymentForm.resident_id">
              <option v-for="res in residents" :key="res.id" :value="res.id">{{ res.name }} (Unidad: {{ res.unit }})</option>
            </select>
          </div>
          <div class="form-group">
            <label>Concepto</label>
            <input type="text" class="form-control" required placeholder="Ej: Cuota Mantenimiento Mayo 2026" v-model="paymentForm.concept">
          </div>
          <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 16px">
            <div class="form-group">
              <label>Monto ($)</label>
              <input type="number" class="form-control" required min="0.01" step="0.01" v-model.number="paymentForm.amount">
            </div>
            <div class="form-group">
              <label>Fecha Vencimiento</label>
              <input type="date" class="form-control" required v-model="paymentForm.due_date">
            </div>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn btn-secondary" @click="showPaymentModal = false">Cancelar</button>
            <button type="submit" class="btn btn-primary">Registrar Cargo</button>
          </div>
        </form>
      </div>
    </div>

    <!-- MODAL: REPORTAR INCIDENCIA -->
    <div class="modal-overlay" v-if="showIncidentModal">
      <div class="modal-content">
        <button class="modal-close" @click="showIncidentModal = false">×</button>
        <h2 class="modal-title">Crear Reporte de Incidencia</h2>
        <p class="modal-subtitle">Describe la anomalía observada en el condominio</p>
        
        <form @submit.prevent="saveIncident">
          <div class="form-group">
            <label>Título / Problema</label>
            <input type="text" class="form-control" required placeholder="Ej: Fuga de agua en estacionamiento" v-model="incidentForm.title">
          </div>
          <div class="form-group">
            <label>Residente que Reporta</label>
            <select class="form-control" required v-model="incidentForm.resident_id">
              <option v-for="res in residents" :key="res.id" :value="res.id">{{ res.name }} (Unidad: {{ res.unit }})</option>
            </select>
          </div>
          <div class="form-group">
            <label>Prioridad</label>
            <select class="form-control" v-model="incidentForm.priority">
              <option value="Baja">Baja (Mínimo impacto)</option>
              <option value="Media">Media (Impacto moderado)</option>
              <option value="Alta">Alta (Peligro/Cierre de área)</option>
            </select>
          </div>
          <div class="form-group">
            <label>Descripción / Comentarios</label>
            <textarea class="form-control" rows="3" placeholder="Detalles de la incidencia..." v-model="incidentForm.description"></textarea>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn btn-secondary" @click="showIncidentModal = false">Cancelar</button>
            <button type="submit" class="btn btn-primary">Enviar Reporte</button>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>
