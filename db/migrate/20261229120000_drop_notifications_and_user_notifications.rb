class DropNotificationsAndUserNotifications < ActiveRecord::Migration[8.1]
  def up
    drop_table :user_notifications
    drop_table :notifications
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
