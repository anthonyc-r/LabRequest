class EquipmentController < ApplicationController
  before_action :require_technician, except: [ :index ]
  before_action :set_equipment, only: [ :edit, :update, :archive ]

  def index
    @equipment = current_organization.equipment.active.order(:name)
    @categories = @equipment.distinct.pluck(:category).sort
    @equipment = @equipment.where("name LIKE ?", "%#{Equipment.sanitize_sql_like(params[:q].to_s)}%") if params[:q].present?
    @equipment = @equipment.where(category: params[:category]) if params[:category].present?
  end

  def new
    @equipment = current_organization.equipment.new(category: "General")
  end

  def create
    @equipment = current_organization.equipment.new(equipment_params)
    if @equipment.save
      redirect_to equipment_index_path, notice: "Equipment added to your inventory."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    current_organization.with_lock do
      current_organization.touch
      if @equipment.update(equipment_params)
        redirect_to equipment_index_path, notice: "Equipment updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end
  end

  def archive
    current_organization.with_lock do
      current_organization.touch
      if @equipment.update(archived: true)
        redirect_to equipment_index_path, notice: "Equipment archived. Previous requests are preserved."
      else
        redirect_to edit_equipment_path(@equipment), alert: @equipment.errors.full_messages.to_sentence
      end
    end
  end

  private

  def set_equipment
    @equipment = current_organization.equipment.active.find(params[:id])
  end

  def equipment_params
    params.require(:equipment).permit(:name, :category, :location, :quantity, :preparation_minutes, :notes)
  end
end
