class UpdateCategoryOnNotifications < ActiveRecord::Migration[6.1]
  def change
    execute "UPDATE notifications SET category = 1 WHERE category IS NULL"  
  end
end
