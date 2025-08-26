class MessagesController < ApplicationController
  before_action :set_conversation
  before_action :set_message, only: %i[update destroy]

  # GET /messages
  # GET /messages.json
  def index
    @messages = @conversation.messages
    authorize @conversation, policy_class: ConversationPolicy
  end

  def show
  end

  # POST /messages
  # POST /messages.json
  def create
    @message = Message.new message_params
    @message.user = current_user
    @message.conversation = @conversation
    authorize @message

    if @message.save
      render :show, status: :created
    else
      render json: @message.errors, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /messages/1
  # PATCH/PUT /messages/1.json
  def update
    if @message.update message_params
      render :show, status: :ok, location: @message
    else
      render json: @message.errors, status: :unprocessable_entity
    end
  end

  # DELETE /messages/1
  # DELETE /messages/1.json
  def destroy
    @message.destroy!
    head :no_content
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_message
    @message = @conversation.messages.find params[:id]
    authorize @message
  end

  def set_conversation
    @conversation = conversations.find params[:conversation_id]
  end

  # Only allow a list of trusted parameters through.
  def message_params
    params.require(:message).permit(:user_id, :content, :conversation_id)
  end
end
