class EquipmentRequestsController < ApplicationController
  before_action :set_request, only: [ :show, :review, :cancel ]
  before_action :require_technician, only: [ :review ]

  def index
    @requests = visible_requests.includes(:user, request_items: :equipment).order(starts_at: :desc)
    @requests = @requests.where(status: params[:status]) if EquipmentRequest.statuses.key?(params[:status])
    @requests = @requests.where("title LIKE ? OR room LIKE ?", *Array.new(2, "%#{EquipmentRequest.sanitize_sql_like(params[:q].to_s)}%")) if params[:q].present?
  end

  def new
    @equipment_request = current_organization.equipment_requests.new(starts_at: Date.tomorrow.in_time_zone.change(hour: 9), ends_at: Date.tomorrow.in_time_zone.change(hour: 10))
    prepare_equipment
  end

  def create
    @equipment_request = current_organization.equipment_requests.new(request_params)
    @equipment_request.user = current_user
    if @equipment_request.save
      redirect_to @equipment_request, notice: "Request sent to your lab technicians."
    else
      prepare_equipment
      render :new, status: :unprocessable_entity
    end
  end

  def show; end

  def review
    @equipment_request.decide!(params[:decision], current_user, params[:decision_note])
    redirect_to @equipment_request, notice: "Request #{@equipment_request.status}."
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    redirect_to @equipment_request, alert: error.message
  end

  def cancel
    @equipment_request.cancel!(current_user)
    redirect_to @equipment_request, notice: "Request cancelled. The equipment is available for other lessons."
  rescue ArgumentError => error
    redirect_to @equipment_request, alert: error.message
  end

  private

  def set_request
    @equipment_request = visible_requests.includes(:user, request_items: :equipment).find(params[:id])
  end

  def prepare_equipment
    @equipment = current_organization.equipment.active.order(:category, :name)
    @equipment.each do |item|
      @equipment_request.request_items.build(equipment: item) unless @equipment_request.request_items.any? { |line| line.equipment_id == item.id }
    end
    # Invalid foreign-school IDs are never echoed back into the form.
    @equipment_request.request_items.target.select! { |line| @equipment.any? { |item| item.id == line.equipment_id } }
  end

  def request_params
    params.require(:equipment_request).permit(:title, :room, :class_name, :starts_at, :ends_at, :notes, request_items_attributes: [ :equipment_id, :quantity ])
  end
end
