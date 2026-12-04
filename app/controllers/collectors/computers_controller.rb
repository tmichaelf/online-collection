# The computers a collector owns. Everyone can browse them, like the rest of a collection.
# Only the collector can add, change or remove them, and superadmins can step in for anyone.
# Anyone else gets a 404 rather than learning which computers they may not touch.
class Collectors::ComputersController < ApplicationController
  skip_before_action :authenticate_user!, only: %i[ index show ]

  before_action :set_collector
  before_action :require_keeper, except: %i[ index show ]
  before_action :set_computer, only: %i[ show edit update destroy ]

  def index
    @computers = @collector.computers.with_attached_photo.by_name
  end

  def show
  end

  def new
    @computer = @collector.computers.new
  end

  def create
    @computer = @collector.computers.new(computer_params)

    if @computer.save
      redirect_to collector_computer_path(@collector, @computer), notice: "#{@computer.name} was added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @computer.update(computer_params)
      redirect_to collector_computer_path(@collector, @computer), notice: "#{@computer.name} was saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @computer.destroy
    redirect_to collector_computers_path(@collector), notice: "#{@computer.name} was removed.", status: :see_other
  end

  private
    def set_collector
      @collector = User.find_by!(username: params.expect(:collector_username))
    end

    def set_computer
      @computer = @collector.computers.find(params.expect(:id))
    end

    def require_keeper
      raise ActiveRecord::RecordNotFound unless current_user.can_manage?(@collector)
    end

    def computer_params
      params.expect(computer: [ :name, :manufacturer, :release_year, :form_factor, :status, :serial_number, :acquired_on,
        :photo, :remove_photo, :notes, *Computer::HARDWARE.keys ])
    end
end
