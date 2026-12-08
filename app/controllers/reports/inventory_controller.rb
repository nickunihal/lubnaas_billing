
module Reports
  class InventoryController < ApplicationController
    def index
      @report = Reports::InventoryReport.new.call
    end
  end
end
