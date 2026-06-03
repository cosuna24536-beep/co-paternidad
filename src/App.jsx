import React, { useState, useEffect } from 'react';
import { Calendar, DollarSign, MapPin, Users, Plus, Trash2, CheckCircle, Circle, AlertCircle, MessageSquare, CreditCard } from 'lucide-react';
import AgreementCenter from './components/AgreementCenter';
import IntroVideo from './components/IntroVideo';
import Paywall from './components/Paywall';
import SubscriptionBanner from './components/SubscriptionBanner';
import SubscriptionPanel from './components/SubscriptionPanel';
import { INITIAL_AGREEMENTS } from './domain/agreements';
import {
  DEFAULT_FAMILY_SUBSCRIPTION,
  ENTITLEMENTS,
  FAMILY_MEMBERS,
  createPrototypeSubscription,
  hasEntitlement
} from './domain/subscriptions';

const CoParentingApp = () => {
  // Estado principal
  const [currentUser, setCurrentUser] = useState(null);
  const [children, setChildren] = useState([
    { id: 1, name: 'Sofía', age: 8, photo: '👧' }
  ]);
  const [selectedChild, setSelectedChild] = useState(1);
  const [activeTab, setActiveTab] = useState('events');
  
  // Datos simulados
  const [events, setEvents] = useState([
    {
      id: 1,
      childId: 1,
      title: 'Clase de Piano',
      type: 'activity',
      date: '2026-05-28',
      time: '16:00',
      location: 'Centro de Música Downtown',
      createdBy: 'mamá',
      status: 'confirmed',
      description: 'Clase semanal de piano - Prof. García'
    },
    {
      id: 2,
      childId: 1,
      title: 'Viaje a Playa',
      type: 'trip',
      date: '2026-06-15',
      endDate: '2026-06-17',
      location: 'Playa Blanca',
      createdBy: 'papá',
      status: 'planning',
      description: 'Fin de semana en la playa, salida el viernes por la tarde',
      budget: 2500
    }
  ]);

  const [expenses, setExpenses] = useState([
    {
      id: 1,
      childId: 1,
      description: 'Uniformes escolares',
      amount: 450,
      category: 'educación',
      date: '2026-05-20',
      paidBy: 'mamá',
      split: 'igual',
      status: 'pending'
    },
    {
      id: 2,
      childId: 1,
      description: 'Medicinas (gripe)',
      amount: 120,
      category: 'salud',
      date: '2026-05-18',
      paidBy: 'papá',
      split: 'igual',
      status: 'settled'
    }
  ]);

  const [todos, setTodos] = useState([
    {
      id: 1,
      childId: 1,
      task: 'Renovar pasaporte',
      dueDate: '2026-06-10',
      assignedTo: 'mamá',
      priority: 'high',
      completed: false,
      notes: 'Para el viaje a la playa'
    },
    {
      id: 2,
      childId: 1,
      task: 'Comprar útiles escolares',
      dueDate: '2026-06-05',
      assignedTo: 'papá',
      priority: 'medium',
      completed: false
    }
  ]);

  const [familyMembers] = useState(FAMILY_MEMBERS);
  const [familySubscription, setFamilySubscription] = useState(DEFAULT_FAMILY_SUBSCRIPTION);
  const [agreements, setAgreements] = useState(INITIAL_AGREEMENTS);

  // Mock login
  useEffect(() => {
    setCurrentUser({
      id: 'user_mama',
      name: 'Mamá',
      role: 'madre',
      color: 'from-rose-400 to-pink-600'
    });
  }, []);

  // Funciones
  const addEvent = () => {
    const newEvent = {
      id: Math.max(...events.map(e => e.id), 0) + 1,
      childId: selectedChild,
      title: 'Nuevo evento',
      type: 'activity',
      date: new Date().toISOString().split('T')[0],
      time: '15:00',
      location: '',
      createdBy: currentUser?.name?.toLowerCase() || 'mama',
      status: 'confirmed',
      description: ''
    };
    setEvents([...events, newEvent]);
  };

  const deleteEvent = (id) => {
    setEvents(events.filter(e => e.id !== id));
  };

  const addExpense = () => {
    const newExpense = {
      id: Math.max(...expenses.map(e => e.id), 0) + 1,
      childId: selectedChild,
      description: 'Nuevo gasto',
      amount: 0,
      category: 'otro',
      date: new Date().toISOString().split('T')[0],
      paidBy: currentUser?.name?.toLowerCase() || 'mama',
      split: 'igual',
      status: 'pending'
    };
    setExpenses([...expenses, newExpense]);
  };

  const toggleTodo = (id) => {
    setTodos(todos.map(t =>
      t.id === id ? { ...t, completed: !t.completed } : t
    ));
  };

  const deleteTodo = (id) => {
    setTodos(todos.filter(t => t.id !== id));
  };

  const getTypeIcon = (type) => {
    switch (type) {
      case 'activity': return '🎨';
      case 'medical': return '🏥';
      case 'school': return '📚';
      case 'trip': return '✈️';
      case 'birthday': return '🎂';
      case 'sports': return '⚽';
      default: return '📌';
    }
  };

  const getCategoryColor = (category) => {
    const colors = {
      educación: 'bg-blue-100 text-blue-800',
      salud: 'bg-red-100 text-red-800',
      transporte: 'bg-yellow-100 text-yellow-800',
      alimentación: 'bg-green-100 text-green-800',
      ropa: 'bg-purple-100 text-purple-800',
      entretenimiento: 'bg-indigo-100 text-indigo-800',
      otro: 'bg-gray-100 text-gray-800'
    };
    return colors[category] || colors.otro;
  };

  const getStatusColor = (status) => {
    switch (status) {
      case 'confirmed': return 'text-green-600';
      case 'planning': return 'text-yellow-600';
      case 'pending': return 'text-orange-600';
      case 'settled': return 'text-green-600';
      case 'completed': return 'text-green-600';
      default: return 'text-gray-600';
    }
  };

  const childData = children.find(c => c.id === selectedChild);
  const childEvents = events.filter(e => e.childId === selectedChild);
  const childExpenses = expenses.filter(e => e.childId === selectedChild);
  const childTodos = todos.filter(t => t.childId === selectedChild);

  const totalBalance = childExpenses.reduce((acc, exp) => {
    const amount = exp.split === 'igual' ? exp.amount / 2 : exp.amount;
    return acc + (exp.paidBy === 'mamá' ? amount : -amount);
  }, 0);

  const payer = familyMembers.find(member => member.id === familySubscription?.payerUserId);
  const hasEssentialAccess = hasEntitlement(familySubscription, ENTITLEMENTS.ESSENTIAL_ACCESS);
  const hasAiAccess = hasEntitlement(familySubscription, ENTITLEMENTS.AI_ACCESS);

  const startPrototypeTrial = (planId) => {
    setFamilySubscription(createPrototypeSubscription(planId, currentUser?.id || 'user_mama'));
    setActiveTab(planId === 'plus_ia_monthly' ? 'agreements' : 'events');
  };

  const restorePrototypePurchase = () => {
    setFamilySubscription(DEFAULT_FAMILY_SUBSCRIPTION);
    setActiveTab('events');
  };

  const setPrototypeSubscriptionStatus = (status) => {
    setFamilySubscription({
      ...familySubscription,
      status
    });
  };

  const respondToAgreement = (agreementId, status) => {
    setAgreements(agreements.map(agreement =>
      agreement.id === agreementId
        ? {
            ...agreement,
            status,
            auditTrail: [
              ...agreement.auditTrail,
              `${currentUser?.name || 'Usuario'} marco la solicitud como ${status}`
            ]
          }
        : agreement
    ));
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-slate-50 via-blue-50 to-slate-100">
      {/* Header */}
      <header className="sticky top-0 z-50 bg-white/80 backdrop-blur-md border-b border-slate-200/50 shadow-sm">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className={`w-12 h-12 rounded-full bg-gradient-to-br ${currentUser?.color} flex items-center justify-center text-white text-xl font-bold shadow-lg`}>
                ❤️
              </div>
              <div>
                <h1 className="text-2xl font-bold text-slate-900">CoParenting</h1>
                <p className="text-sm text-slate-500">Crianza coordinada sin conflictos</p>
              </div>
            </div>
            <div className="flex items-center gap-4">
              <div className="text-right hidden sm:block">
                <p className="text-sm font-medium text-slate-900">{currentUser?.name}</p>
                <p className="text-xs text-slate-500">Sesión iniciada</p>
              </div>
            </div>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {!hasEssentialAccess ? (
          <Paywall
            onStartTrial={startPrototypeTrial}
            onRestorePurchase={restorePrototypePurchase}
          />
        ) : (
          <>
            <SubscriptionBanner
              subscription={familySubscription}
              payer={payer}
              onManage={() => setActiveTab('subscription')}
            />

        {/* Selector de hijo */}
        <div className="mb-8">
          <div className="flex items-center gap-2 mb-4">
            <Users className="w-5 h-5 text-slate-600" />
            <h2 className="text-lg font-semibold text-slate-900">Mis Hijos</h2>
          </div>
          <div className="flex gap-3 flex-wrap">
            {children.map(child => (
              <button
                key={child.id}
                onClick={() => setSelectedChild(child.id)}
                className={`px-5 py-3 rounded-xl font-medium transition-all ${
                  selectedChild === child.id
                    ? 'bg-gradient-to-r from-blue-500 to-blue-600 text-white shadow-lg'
                    : 'bg-white text-slate-700 border border-slate-200 hover:border-blue-300 hover:shadow-md'
                }`}
              >
                <span className="text-xl mr-2">{child.photo}</span>
                {child.name}
              </button>
            ))}
          </div>
        </div>

        {/* Tabs */}
        <div className="mb-6">
          <div className="flex gap-2 bg-white rounded-xl p-1 w-fit shadow-sm border border-slate-200">
            {[
              { id: 'events', label: 'Eventos', icon: Calendar },
              { id: 'expenses', label: 'Gastos', icon: DollarSign },
              { id: 'todos', label: 'Pendientes', icon: AlertCircle },
              { id: 'agreements', label: 'Acuerdos', icon: MessageSquare },
              { id: 'subscription', label: 'Suscripcion', icon: CreditCard }
            ].map(tab => {
              const Icon = tab.icon;
              return (
                <button
                  key={tab.id}
                  onClick={() => setActiveTab(tab.id)}
                  className={`px-4 py-2 rounded-lg font-medium flex items-center gap-2 transition-all ${
                    activeTab === tab.id
                      ? 'bg-gradient-to-r from-blue-500 to-blue-600 text-white'
                      : 'text-slate-600 hover:text-slate-900'
                  }`}
                >
                  <Icon className="w-4 h-4" />
                  {tab.label}
                </button>
              );
            })}
          </div>
        </div>

        {/* Contenido por pestaña */}
        {activeTab === 'events' && (
          <div className="space-y-6">
            <div className="flex justify-between items-center">
              <h3 className="text-xl font-bold text-slate-900">Eventos y Actividades</h3>
              <button
                onClick={addEvent}
                className="flex items-center gap-2 px-4 py-2 bg-gradient-to-r from-blue-500 to-blue-600 text-white rounded-lg hover:shadow-lg transition-all font-medium"
              >
                <Plus className="w-5 h-5" />
                Nuevo Evento
              </button>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              {childEvents.length > 0 ? (
                childEvents.map(event => (
                  <div
                    key={event.id}
                    className="bg-white rounded-xl p-5 border border-slate-200 hover:shadow-lg transition-all group"
                  >
                    <div className="flex justify-between items-start mb-3">
                      <div className="flex items-start gap-3">
                        <span className="text-3xl">{getTypeIcon(event.type)}</span>
                        <div className="flex-1">
                          <h4 className="font-bold text-slate-900">{event.title}</h4>
                          <p className="text-xs text-slate-500">Publicado por {event.createdBy}</p>
                        </div>
                      </div>
                      <button
                        onClick={() => deleteEvent(event.id)}
                        className="p-2 opacity-0 group-hover:opacity-100 transition-opacity text-red-500 hover:bg-red-50 rounded-lg"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>

                    <div className="space-y-2 mb-4">
                      <div className="flex items-center gap-2 text-sm text-slate-600">
                        <Calendar className="w-4 h-4" />
                        <span>{event.date}</span>
                        {event.time && <span className="font-medium">{event.time}</span>}
                      </div>
                      {event.location && (
                        <div className="flex items-center gap-2 text-sm text-slate-600">
                          <MapPin className="w-4 h-4" />
                          <span>{event.location}</span>
                        </div>
                      )}
                      {event.description && (
                        <p className="text-sm text-slate-600 bg-slate-50 p-2 rounded-lg">
                          {event.description}
                        </p>
                      )}
                    </div>

                    <div className="flex justify-between items-center pt-3 border-t border-slate-100">
                      <span className={`text-xs font-semibold uppercase tracking-wide ${getStatusColor(event.status)}`}>
                        {event.status}
                      </span>
                      {event.budget && (
                        <span className="text-sm font-bold text-blue-600">
                          ${event.budget.toLocaleString()}
                        </span>
                      )}
                    </div>
                  </div>
                ))
              ) : (
                <div className="col-span-2 text-center py-12 bg-white rounded-xl border border-slate-200">
                  <Calendar className="w-12 h-12 text-slate-300 mx-auto mb-3" />
                  <p className="text-slate-500">Sin eventos registrados</p>
                </div>
              )}
            </div>
          </div>
        )}

        {activeTab === 'expenses' && (
          <div className="space-y-6">
            <div className="flex justify-between items-center">
              <h3 className="text-xl font-bold text-slate-900">Gastos Compartidos</h3>
              <button
                onClick={addExpense}
                className="flex items-center gap-2 px-4 py-2 bg-gradient-to-r from-green-500 to-green-600 text-white rounded-lg hover:shadow-lg transition-all font-medium"
              >
                <Plus className="w-5 h-5" />
                Nuevo Gasto
              </button>
            </div>

            {/* Balance */}
            <div className="bg-gradient-to-br from-blue-600 to-blue-700 text-white rounded-xl p-6 shadow-lg">
              <p className="text-sm opacity-90 mb-1">Balance de gastos</p>
              <div className="flex items-baseline gap-2">
                <span className="text-4xl font-bold">
                  ${Math.abs(totalBalance).toLocaleString()}
                </span>
                <span className="text-sm opacity-90">
                  {totalBalance > 0 ? 'Papá debe a Mamá' : 'Mamá debe a Papá'}
                </span>
              </div>
            </div>

            {/* Gastos */}
            <div className="space-y-3">
              {childExpenses.length > 0 ? (
                childExpenses.map(expense => (
                  <div
                    key={expense.id}
                    className="bg-white rounded-xl p-4 border border-slate-200 hover:shadow-md transition-all"
                  >
                    <div className="flex items-start justify-between">
                      <div className="flex-1">
                        <div className="flex items-center gap-3 mb-2">
                          <span className={`px-3 py-1 rounded-full text-sm font-semibold ${getCategoryColor(expense.category)}`}>
                            {expense.category}
                          </span>
                          <span className="text-xs text-slate-500">{expense.date}</span>
                        </div>
                        <h4 className="font-bold text-slate-900 mb-1">{expense.description}</h4>
                        <p className="text-sm text-slate-600">
                          Pagado por <span className="font-semibold">{expense.paidBy}</span>
                          {expense.split === 'igual' && ' • Se divide a mitades'}
                        </p>
                      </div>
                      <div className="text-right">
                        <p className="text-2xl font-bold text-slate-900">
                          ${expense.amount.toLocaleString()}
                        </p>
                        <span className={`text-xs font-semibold uppercase ${
                          expense.status === 'settled' ? 'text-green-600' : 'text-orange-600'
                        }`}>
                          {expense.status}
                        </span>
                      </div>
                    </div>
                  </div>
                ))
              ) : (
                <div className="text-center py-12 bg-white rounded-xl border border-slate-200">
                  <DollarSign className="w-12 h-12 text-slate-300 mx-auto mb-3" />
                  <p className="text-slate-500">Sin gastos registrados</p>
                </div>
              )}
            </div>
          </div>
        )}

        {activeTab === 'todos' && (
          <div className="space-y-6">
            <div className="flex justify-between items-center">
              <h3 className="text-xl font-bold text-slate-900">Tareas Pendientes</h3>
              <button
                onClick={() => {
                  const newTodo = {
                    id: Math.max(...todos.map(t => t.id), 0) + 1,
                    childId: selectedChild,
                    task: 'Nueva tarea',
                    dueDate: new Date().toISOString().split('T')[0],
                    assignedTo: currentUser?.name?.toLowerCase() || 'mama',
                    priority: 'medium',
                    completed: false
                  };
                  setTodos([...todos, newTodo]);
                }}
                className="flex items-center gap-2 px-4 py-2 bg-gradient-to-r from-purple-500 to-purple-600 text-white rounded-lg hover:shadow-lg transition-all font-medium"
              >
                <Plus className="w-5 h-5" />
                Nueva Tarea
              </button>
            </div>

            <div className="space-y-3">
              {childTodos.length > 0 ? (
                childTodos.map(todo => (
                  <div
                    key={todo.id}
                    className={`bg-white rounded-xl p-4 border transition-all ${
                      todo.completed
                        ? 'border-slate-200 bg-slate-50'
                        : 'border-slate-200 hover:shadow-md'
                    }`}
                  >
                    <div className="flex items-start gap-3">
                      <button
                        onClick={() => toggleTodo(todo.id)}
                        className="mt-1 flex-shrink-0"
                      >
                        {todo.completed ? (
                          <CheckCircle className="w-6 h-6 text-green-500" />
                        ) : (
                          <Circle className="w-6 h-6 text-slate-300 hover:text-blue-500" />
                        )}
                      </button>
                      <div className="flex-1">
                        <h4 className={`font-bold ${
                          todo.completed
                            ? 'text-slate-400 line-through'
                            : 'text-slate-900'
                        }`}>
                          {todo.task}
                        </h4>
                        <div className="flex items-center gap-3 mt-2 text-sm text-slate-600">
                          <span className="flex items-center gap-1">
                            📅 {todo.dueDate}
                          </span>
                          <span className="flex items-center gap-1">
                            👤 {todo.assignedTo}
                          </span>
                          <span className={`px-2 py-1 rounded text-xs font-semibold ${
                            todo.priority === 'high'
                              ? 'bg-red-100 text-red-800'
                              : todo.priority === 'medium'
                              ? 'bg-yellow-100 text-yellow-800'
                              : 'bg-blue-100 text-blue-800'
                          }`}>
                            {todo.priority}
                          </span>
                        </div>
                        {todo.notes && (
                          <p className="text-sm text-slate-500 mt-2 bg-slate-50 p-2 rounded">
                            {todo.notes}
                          </p>
                        )}
                      </div>
                      <button
                        onClick={() => deleteTodo(todo.id)}
                        className="p-2 text-red-500 hover:bg-red-50 rounded-lg transition-colors"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                  </div>
                ))
              ) : (
                <div className="text-center py-12 bg-white rounded-xl border border-slate-200">
                  <AlertCircle className="w-12 h-12 text-slate-300 mx-auto mb-3" />
                  <p className="text-slate-500">Sin tareas pendientes</p>
                </div>
              )}
            </div>
          </div>
        )}

        {activeTab === 'agreements' && (
          <AgreementCenter
            agreements={agreements.filter(agreement => agreement.childId === selectedChild)}
            hasAiAccess={hasAiAccess}
            onRespond={respondToAgreement}
          />
        )}

        {activeTab === 'subscription' && (
          <SubscriptionPanel
            subscription={familySubscription}
            familyMembers={familyMembers}
            onStartTrial={startPrototypeTrial}
            onExpirePrototype={setPrototypeSubscriptionStatus}
          />
        )}
          </>
        )}
      </main>

      {/* Footer */}
      <footer className="border-t border-slate-200 bg-white mt-12">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6 text-center text-sm text-slate-600">
          <p>CoParenting • Crianza coordinada sin conflictos • Desarrollado con ❤️</p>
        </div>
      </footer>
    </div>
  );
};

const INTRO_STORAGE_KEY = 'coparentingIntroSeen';

const shouldShowIntro = () => {
  try {
    return window.sessionStorage.getItem(INTRO_STORAGE_KEY) !== 'true';
  } catch {
    return true;
  }
};

const App = () => {
  const [showIntro, setShowIntro] = useState(shouldShowIntro);

  const handleIntroComplete = () => {
    try {
      window.sessionStorage.setItem(INTRO_STORAGE_KEY, 'true');
    } catch {
      // The app should still load when storage is unavailable.
    }

    setShowIntro(false);
  };

  if (showIntro) {
    return <IntroVideo onComplete={handleIntroComplete} />;
  }

  return <CoParentingApp />;
};

export default App;
