class BankAccount < ApplicationRecord
  belongs_to :bank
  belongs_to :bank_office, optional: true

  validates :code, :presence => true
  validates :name, :presence => true, uniqueness: {case_sensitive: false}
  validates :holder_name, :presence => true
  validates_with Validators::ReferencedOnDeletionValidator
  validates_with Validators::ReferencedOnDisableValidator

  def bank_name
    return nil unless bank
    bank.name
  end
  
  def bank_office_name
    return nil unless bank_office
    bank_office.name
  end

  def financial_account_type_name
    FINANCIAL_ACCOUNT_TYPES[financial_account_type]
  end

end
