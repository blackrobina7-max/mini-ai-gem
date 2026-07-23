module Ai
  module Chat
    class ApplicationRecord < ActiveRecord::Base
      self.abstract_class = true
    end
  end
end
