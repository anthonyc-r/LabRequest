class DemoWorkspace
  LIFETIME = 2.hours
  MAX_ACTIVE = 100
  class Full < StandardError; end

  def self.create!
    purge_expired!
    Organization.transaction do
      raise Full, "The demo is busy. Please try again later." if Organization.where.not(demo_expires_at: nil).count >= MAX_ACTIVE
      school = Organization.create!(name: "Oakwood Academy · Demo", time_zone: "London", demo_expires_at: LIFETIME.from_now)
      DemoSampleData.populate!(school)
      school
    end
  end

  def self.purge_expired!
    Organization.where("demo_expires_at <= ?", Time.current).find_each do |school|
      school.with_lock do
        next unless school.demo_expires_at <= Time.current
        RequestItem.where(equipment_request_id: school.equipment_requests.select(:id)).delete_all
        EquipmentRequest.where(organization_id: school.id).delete_all
        Invitation.where(organization_id: school.id).delete_all
        Equipment.where(organization_id: school.id).delete_all
        Membership.where(organization_id: school.id).delete_all
        User.where(demo_organization_id: school.id).delete_all
        school.destroy!
      end
    end
  end
end
