class AddColumnSocialInsuranceCollectedInCurrentMonthOnCompanies < ActiveRecord::Migration[8.1]
  def change
    add_column :companies, :social_insurance_collected_in_current_month, :boolean, default: false, null: false
  end
end
