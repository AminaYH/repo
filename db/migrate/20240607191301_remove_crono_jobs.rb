# frozen_string_literal: true

class RemoveCronoJobs < ActiveRecord::Migration[7.1]
  def change
    drop_table "crono_jobs" do |t|
      t.string "job_id", null: false
      t.text "log"
      t.datetime "last_performed_at", precision: nil
      t.boolean "healthy"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.index ["job_id"], name: "index_crono_jobs_on_job_id", unique: true
    end
  end
end
