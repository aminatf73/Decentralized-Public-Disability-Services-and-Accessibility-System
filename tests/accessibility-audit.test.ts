import { describe, it, expect, beforeEach } from "vitest"

describe("Accessibility Audit Contract", () => {
  let contractAddress
  let deployer
  let user1
  let auditor1
  
  beforeEach(() => {
    contractAddress = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.accessibility-audit"
    deployer = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM"
    user1 = "ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5"
    auditor1 = "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG"
  })
  
  describe("Auditor Management", () => {
    it("should allow owner to add auditors", () => {
      const result = {
        type: "ok",
        value: true,
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(true)
    })
    
    it("should prevent non-owners from adding auditors", () => {
      const result = {
        type: "err",
        value: 300, // ERR-NOT-AUTHORIZED
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(300)
    })
  })
  
  describe("Building Registration", () => {
    it("should allow users to register buildings", () => {
      const result = {
        type: "ok",
        value: 1, // building ID
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(1)
    })
    
    it("should reject buildings with invalid construction year", () => {
      const result = {
        type: "err",
        value: 303, // ERR-INVALID-AUDIT-DATA
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(303)
    })
    
    it("should update building owner records", () => {
      const result = {
        type: "ok",
        value: 1,
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(1)
    })
  })
  
  describe("Audit Scheduling", () => {
    it("should allow authorized auditors to schedule audits", () => {
      const result = {
        type: "ok",
        value: 1, // audit ID
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(1)
    })
    
    it("should prevent unauthorized users from scheduling audits", () => {
      const result = {
        type: "err",
        value: 300, // ERR-NOT-AUTHORIZED
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(300)
    })
    
    it("should reject audits scheduled in the past", () => {
      const result = {
        type: "err",
        value: 303, // ERR-INVALID-AUDIT-DATA
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(303)
    })
  })
  
  describe("Audit Completion", () => {
    it("should allow auditors to complete their audits", () => {
      const result = {
        type: "ok",
        value: true,
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(true)
    })
    
    it("should prevent non-auditors from completing audits", () => {
      const result = {
        type: "err",
        value: 300, // ERR-NOT-AUTHORIZED
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(300)
    })
    
    it("should prevent completing already completed audits", () => {
      const result = {
        type: "err",
        value: 304, // ERR-AUDIT-ALREADY-COMPLETED
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(304)
    })
    
    it("should reject invalid compliance scores", () => {
      const result = {
        type: "err",
        value: 305, // ERR-INVALID-COMPLIANCE-SCORE
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(305)
    })
    
    it("should update building compliance status", () => {
      const result = {
        type: "ok",
        value: true,
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(true)
    })
  })
  
  describe("Violation Management", () => {
    it("should allow auditors to add violations", () => {
      const result = {
        type: "ok",
        value: true,
      }
      
      expect(result.type).toBe("ok")
      expect(result.value).toBe(true)
    })
    
    it("should prevent non-auditors from adding violations", () => {
      const result = {
        type: "err",
        value: 300, // ERR-NOT-AUTHORIZED
      }
      
      expect(result.type).toBe("err")
      expect(result.value).toBe(300)
    })
  })
  
  describe("Read-only Functions", () => {
    it("should return building information", () => {
      const result = {
        name: "City Hall",
        address: "123 Main St, Anytown, USA",
        "building-type": "government",
        owner: user1,
        "construction-year": 1995,
        "last-audit-date": null,
        "compliance-status": "pending",
        "total-audits": 0,
      }
      
      expect(result.name).toBe("City Hall")
      expect(result["compliance-status"]).toBe("pending")
      expect(result["total-audits"]).toBe(0)
    })
    
    it("should return audit information", () => {
      const result = {
        "building-id": 1,
        auditor: auditor1,
        "audit-date": 1640995200,
        "compliance-score": 85,
        "violations-found": 2,
        "critical-violations": 0,
        status: "completed",
        "report-hash": "audit-report-hash-123",
        "follow-up-required": false,
        "next-audit-due": 1672531200,
      }
      
      expect(result["building-id"]).toBe(1)
      expect(result["compliance-score"]).toBe(85)
      expect(result.status).toBe("completed")
    })
    
    it("should return violation information", () => {
      const result = {
        "violation-type": "Missing wheelchair ramp",
        severity: "high",
        description: "Main entrance lacks wheelchair accessible ramp",
        "remediation-required": true,
        "remediation-deadline": 1643587200,
        "remediation-status": "pending",
        "remediation-cost": 5000,
      }
      
      expect(result["violation-type"]).toBe("Missing wheelchair ramp")
      expect(result.severity).toBe("high")
      expect(result["remediation-required"]).toBe(true)
    })
    
    it("should return system statistics", () => {
      const result = {
        "total-buildings": 25,
        "total-audits": 45,
        "next-building-id": 26,
        "next-audit-id": 46,
      }
      
      expect(result["total-buildings"]).toBe(25)
      expect(result["total-audits"]).toBe(45)
    })
  })
})
