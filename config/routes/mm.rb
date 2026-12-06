Rails.application.routes.draw do
  get 'mm', to: 'mm#index'

  namespace :mm do
    resources :accounts do
      collection do
        get 'add_sub_account'
        get 'list_tree'
        post 'update_tree'
      end
    end

    resources :bank_accounts do
      member do
        post 'disable'
      end
    end

    resources :banks do
      collection do
        get 'add_bank_office'
      end
      member do
        post 'disable'
      end
    end

    resources :branches
    resources :business_offices do
      member do
        post 'disable'
        post 'enable'
      end
    end
    resources :careers

    resources :companies, only: ['index', 'show', 'edit', 'update'] do
      member do
        get 'show_logo'
      end
    end

    resources :customers
    resources :donation_recipients

    resources :employees do
      collection do
        get 'add_branch'
      end
      member do
        post 'disable'
      end
    end

    resources :inhabitant_taxes, except: [:new] do
      collection do
        post 'confirm'
      end
    end
   
    resources :qualifications
    resources :rents
    resources :skills

    resources :simple_slip_templates do
      collection do
        get 'get_keywords'
        get 'get_sub_accounts'
      end
    end

    resources :users do
      collection do
        get 'add_branch'
      end
      member do
        post 'grant_admin'
        post 'revoke_admin'
      end
    end
  end
end
