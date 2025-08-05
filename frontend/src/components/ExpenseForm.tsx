import React, { useState, useEffect } from 'react';
import { useForm } from 'react-hook-form';
import { useMutation, useQuery, useQueryClient } from 'react-query';
import { expenseService } from '../services/api';
import { format } from 'date-fns';

interface ExpenseFormData {
  amount: number;
  category: string;
  subcategory?: string;
  description: string;
  transaction_date: string;
  tags?: string[];
  payment_method?: string;
  location?: string;
  recurring_type?: string;
  recurring_end_date?: string;
  notes?: string;
}

interface Category {
  id: number;
  name: string;
  color: string;
  icon?: string;
  budget_limit?: number;
}

const ExpenseForm: React.FC = () => {
  const [showRecurring, setShowRecurring] = useState(false);
  const [tagInput, setTagInput] = useState('');
  const [tags, setTags] = useState<string[]>([]);
  
  const queryClient = useQueryClient();
  
  const { register, handleSubmit, reset, setValue, watch, formState: { errors } } = useForm<ExpenseFormData>({
    defaultValues: {
      transaction_date: format(new Date(), 'yyyy-MM-dd'),
      amount: 0,
      category: '',
      description: '',
      payment_method: 'cash'
    }
  });

  // Obtener categorías
  const { data: categories = [] } = useQuery<Category[]>('categories', 
    () => expenseService.getCategories()
  );

  // Mutación para crear gasto
  const createExpenseMutation = useMutation(expenseService.createExpense, {
    onSuccess: () => {
      queryClient.invalidateQueries('expenses');
      queryClient.invalidateQueries('summary');
      reset();
      setTags([]);
      alert('💰 Gasto registrado exitosamente!');
    },
    onError: (error: any) => {
      alert('❌ Error al registrar gasto: ' + error.message);
    }
  });

  const onSubmit = (data: ExpenseFormData) => {
    const formattedData = {
      ...data,
      tags: tags.length > 0 ? tags : undefined,
      amount: parseFloat(data.amount.toString())
    };
    
    createExpenseMutation.mutate(formattedData);
  };

  const addTag = () => {
    if (tagInput.trim() && !tags.includes(tagInput.trim())) {
      setTags([...tags, tagInput.trim()]);
      setTagInput('');
    }
  };

  const removeTag = (tagToRemove: string) => {
    setTags(tags.filter(tag => tag !== tagToRemove));
  };

  const paymentMethods = [
    { value: 'cash', label: '💵 Efectivo' },
    { value: 'debit_card', label: '💳 Tarjeta de débito' },
    { value: 'credit_card', label: '💳 Tarjeta de crédito' },
    { value: 'transfer', label: '🏦 Transferencia' },
    { value: 'check', label: '📝 Cheque' },
    { value: 'digital_wallet', label: '📱 Billetera digital' }
  ];

  const recurringTypes = [
    { value: 'daily', label: 'Diario' },
    { value: 'weekly', label: 'Semanal' },
    { value: 'monthly', label: 'Mensual' },
    { value: 'yearly', label: 'Anual' }
  ];

  return (
    <div className="max-w-4xl mx-auto p-6">
      <div className="bg-white rounded-lg shadow-md p-8">
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900 mb-2">💰 Registrar Gasto</h1>
          <p className="text-gray-600">Agrega un nuevo gasto a tu registro financiero</p>
        </div>

        <form onSubmit={handleSubmit(onSubmit)} className="space-y-6">
          {/* Información básica */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {/* Monto */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-2">
                💵 Monto *
              </label>
              <div className="relative">
                <span className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-500 text-lg">
                  $
                </span>
                <input
                  type="number"
                  step="0.01"
                  min="0.01"
                  {...register('amount', { 
                    required: 'El monto es requerido',
                    min: { value: 0.01, message: 'El monto debe ser mayor a 0' }
                  })}
                  className="w-full pl-8 pr-3 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 text-lg"
                  placeholder="0.00"
                />
              </div>
              {errors.amount && (
                <p className="mt-1 text-sm text-red-600">{errors.amount.message}</p>
              )}
            </div>

            {/* Categoría */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-2">
                📂 Categoría *
              </label>
              <select
                {...register('category', { required: 'La categoría es requerida' })}
                className="w-full px-3 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
              >
                <option value="">Seleccionar categoría</option>
                {categories.map((category) => (
                  <option key={category.id} value={category.name}>
                    {category.icon} {category.name}
                  </option>
                ))}
              </select>
              {errors.category && (
                <p className="mt-1 text-sm text-red-600">{errors.category.message}</p>
              )}
            </div>

            {/* Descripción */}
            <div className="md:col-span-2">
              <label className="block text-sm font-medium text-gray-700 mb-2">
                📝 Descripción *
              </label>
              <input
                type="text"
                {...register('description', { required: 'La descripción es requerida' })}
                className="w-full px-3 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                placeholder="¿En qué gastaste?"
              />
              {errors.description && (
                <p className="mt-1 text-sm text-red-600">{errors.description.message}</p>
              )}
            </div>

            {/* Fecha */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-2">
                📅 Fecha de transacción *
              </label>
              <input
                type="date"
                {...register('transaction_date', { required: 'La fecha es requerida' })}
                className="w-full px-3 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
              />
              {errors.transaction_date && (
                <p className="mt-1 text-sm text-red-600">{errors.transaction_date.message}</p>
              )}
            </div>

            {/* Método de pago */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-2">
                💳 Método de pago
              </label>
              <select
                {...register('payment_method')}
                className="w-full px-3 py-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
              >
                {paymentMethods.map((method) => (
                  <option key={method.value} value={method.value}>
                    {method.label}
                  </option>
                ))}
              </select>
            </div>
          </div>

          {/* Detalles adicionales */}
          <div className="bg-gray-50 p-6 rounded-lg">
            <h3 className="text-lg font-semibold text-gray-900 mb-4">📋 Detalles adicionales</h3>
            
            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              {/* Subcategoría */}
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">
                  🏷️ Subcategoría
                </label>
                <input
                  type="text"
                  {...register('subcategory')}
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                  placeholder="Ej: Restaurante, Combustible"
                />
              </div>

              {/* Ubicación */}
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-2">
                  📍 Ubicación
                </label>
                <input
                  type="text"
                  {...register('location')}
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                  placeholder="¿Dónde realizaste el gasto?"
                />
              </div>
            </div>

            {/* Tags */}
            <div className="mt-4">
              <label className="block text-sm font-medium text-gray-700 mb-2">
                🏷️ Etiquetas
              </label>
              <div className="flex flex-wrap gap-2 mb-2">
                {tags.map((tag) => (
                  <span
                    key={tag}
                    className="inline-flex items-center px-3 py-1 rounded-full text-sm bg-blue-100 text-blue-800"
                  >
                    {tag}
                    <button
                      type="button"
                      onClick={() => removeTag(tag)}
                      className="ml-2 text-blue-600 hover:text-blue-800"
                    >
                      ×
                    </button>
                  </span>
                ))}
              </div>
              <div className="flex gap-2">
                <input
                  type="text"
                  value={tagInput}
                  onChange={(e) => setTagInput(e.target.value)}
                  onKeyPress={(e) => e.key === 'Enter' && (e.preventDefault(), addTag())}
                  className="flex-1 px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                  placeholder="Agregar etiqueta"
                />
                <button
                  type="button"
                  onClick={addTag}
                  className="px-4 py-2 bg-blue-500 text-white rounded-lg hover:bg-blue-600 transition-colors"
                >
                  Agregar
                </button>
              </div>
            </div>

            {/* Notas */}
            <div className="mt-4">
              <label className="block text-sm font-medium text-gray-700 mb-2">
                📝 Notas
              </label>
              <textarea
                {...register('notes')}
                rows={3}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                placeholder="Información adicional sobre este gasto..."
              />
            </div>
          </div>

          {/* Gasto recurrente */}
          <div className="bg-yellow-50 p-6 rounded-lg">
            <div className="flex items-center justify-between mb-4">
              <h3 className="text-lg font-semibold text-gray-900">🔄 Gasto recurrente</h3>
              <label className="flex items-center">
                <input
                  type="checkbox"
                  checked={showRecurring}
                  onChange={(e) => setShowRecurring(e.target.checked)}
                  className="rounded border-gray-300 text-blue-600 focus:ring-blue-500"
                />
                <span className="ml-2 text-sm text-gray-700">Es un gasto recurrente</span>
              </label>
            </div>

            {showRecurring && (
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    📅 Frecuencia
                  </label>
                  <select
                    {...register('recurring_type')}
                    className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                  >
                    <option value="">Seleccionar frecuencia</option>
                    {recurringTypes.map((type) => (
                      <option key={type.value} value={type.value}>
                        {type.label}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    🏁 Fecha de finalización
                  </label>
                  <input
                    type="date"
                    {...register('recurring_end_date')}
                    className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                  />
                </div>
              </div>
            )}
          </div>

          {/* Botones */}
          <div className="flex flex-col sm:flex-row gap-4 pt-6">
            <button
              type="submit"
              disabled={createExpenseMutation.isLoading}
              className="flex-1 bg-blue-600 text-white py-3 px-6 rounded-lg hover:bg-blue-700 focus:ring-4 focus:ring-blue-200 transition-all duration-200 font-medium disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {createExpenseMutation.isLoading ? (
                <span className="flex items-center justify-center">
                  <svg className="animate-spin -ml-1 mr-3 h-5 w-5 text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                    <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4"></circle>
                    <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                  </svg>
                  Guardando...
                </span>
              ) : (
                '💰 Registrar Gasto'
              )}
            </button>
            
            <button
              type="button"
              onClick={() => {
                reset();
                setTags([]);
                setShowRecurring(false);
              }}
              className="flex-1 sm:flex-none bg-gray-200 text-gray-800 py-3 px-6 rounded-lg hover:bg-gray-300 transition-colors font-medium"
            >
              🔄 Limpiar
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

export default ExpenseForm;