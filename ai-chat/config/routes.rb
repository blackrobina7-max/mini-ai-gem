Ai::Chat::Engine.routes.draw do
  post "messages", to: "/ai_widget/messages#create", as: :messages
end
