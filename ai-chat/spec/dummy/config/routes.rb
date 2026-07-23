Rails.application.routes.draw do
  mount Ai::Chat::Engine => "/ai-chat"
  root to: "pages#home"
end
