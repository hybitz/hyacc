class AddDisabledToBankAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :bank_accounts, :disabled, :boolean, default: false, null: false
  end
end
