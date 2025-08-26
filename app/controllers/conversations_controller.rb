class ConversationsController < ApplicationController
  include Custom::NestedResources
  before_action :set_conversation, only: %i[show update destroy]

  # GET /conversations
  # GET /conversations.json
  def index
    @conversations = @parent.conversations.order(created_at: :desc).includes(:messages).visible_by current_user
    authorize @parent, policy_class: ConversationPolicy
  end

  # GET /conversations/1
  # GET /conversations/1.json
  def show
  end

  # POST /conversations
  # POST /conversations.json
  def create
    @conversation = @parent.conversations.new conversation_params
    @conversation.user = current_user

    authorize @conversation

    if @conversation.save
      render :show, status: :created
    else
      render json: @conversation.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /conversations/1
  # PATCH/PUT /conversations/1.json
  def update
    if @conversation.update conversation_params
      render :show, status: :ok, location: @conversation
    else
      render json: @conversation.errors, status: :unprocessable_entity
    end
  end

  # DELETE /conversations/1
  # DELETE /conversations/1.json
  def destroy
    @conversation.destroy!
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_conversation
    @conversation = @parent.conversations.find params[:id]
    authorize @conversation
  end

  # Only allow a list of trusted parameters through.
  def conversation_params
    params.require(:conversation).permit(:context_id, :visibility, :user_id, :crisis_cell_id)
  end
end
