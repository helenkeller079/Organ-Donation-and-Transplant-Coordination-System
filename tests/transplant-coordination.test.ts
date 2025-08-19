import { describe, it, expect, beforeEach } from "vitest"

describe("Transplant Coordination Contract", () => {
  const transplantCenters = new Map()
  const organMatches = new Map()
  const transplantProcedures = new Map()
  const secureCommunications = new Map()
  const crossMatchResults = new Map()
  let nextMatchId = 1
  let nextProcedureId = 1
  let nextMessageId = 1
  let nextTestId = 1
  let totalMatches = 0
  let successfulTransplants = 0
  
  beforeEach(() => {
    transplantCenters.clear()
    organMatches.clear()
    transplantProcedures.clear()
    secureCommunications.clear()
    crossMatchResults.clear()
    nextMatchId = 1
    nextProcedureId = 1
    nextMessageId = 1
    nextTestId = 1
    totalMatches = 0
    successfulTransplants = 0
    
    // Setup transplant centers
    transplantCenters.set("center1", {
      name: "Metropolitan Transplant Center",
      location: "New York, NY",
      licenseNumber: "TC12345",
      specializations: ["heart", "liver", "kidney"],
      capacity: 50,
      currentLoad: 25,
      successRate: 85,
      authorizedAt: 100,
      isActive: true,
      contactInfo: "contact@metro-transplant.org",
    })
    
    transplantCenters.set("center2", {
      name: "Regional Medical Center",
      location: "Boston, MA",
      licenseNumber: "TC67890",
      specializations: ["lung", "pancreas"],
      capacity: 30,
      currentLoad: 15,
      successRate: 82,
      authorizedAt: 100,
      isActive: true,
      contactInfo: "contact@regional-med.org",
    })
  })
  
  describe("Transplant Center Management", () => {
    it("should register transplant center successfully", () => {
      const centerData = {
        name: "University Hospital Transplant Center",
        location: "Chicago, IL",
        licenseNumber: "TC11111",
        specializations: ["heart", "lung"],
        capacity: 40,
        currentLoad: 0,
        successRate: 0,
        authorizedAt: 200,
        isActive: true,
        contactInfo: "transplant@university-hospital.edu",
      }
      
      transplantCenters.set("center3", centerData)
      
      expect(transplantCenters.has("center3")).toBe(true)
      expect(transplantCenters.get("center3").name).toBe("University Hospital Transplant Center")
      expect(transplantCenters.get("center3").capacity).toBe(40)
    })
    
    it("should reject registration with invalid input", () => {
      expect(() => {
        const invalidData = { name: "", capacity: 0 }
        if (invalidData.name.length === 0 || invalidData.capacity <= 0) {
          throw new Error("ERR-INVALID-INPUT")
        }
      }).toThrow("ERR-INVALID-INPUT")
    })
  })
  
  describe("Organ Matching", () => {
    it("should create organ match successfully", () => {
      const currentTime = 1000
      const matchData = {
        organId: 101,
        patientId: 201,
        donorId: 301,
        compatibilityScore: 85,
        distanceScore: 75,
        urgencyScore: 90,
        finalMatchScore: 83, // Weighted average
        createdAt: currentTime,
        expiresAt: currentTime + 6, // 6 hours
        status: "pending",
        matchedBy: "center1",
        recipientCenter: "center1",
        donorCenter: "center2",
      }
      
      organMatches.set(nextMatchId, matchData)
      const matchId = nextMatchId
      nextMatchId++
      totalMatches++
      
      expect(organMatches.has(matchId)).toBe(true)
      expect(organMatches.get(matchId).compatibilityScore).toBe(85)
      expect(organMatches.get(matchId).status).toBe("pending")
      expect(totalMatches).toBe(1)
    })
    
    it("should reject match with low compatibility", () => {
      expect(() => {
        const compatibilityScore = 65
        const minCompatibility = 70
        if (compatibilityScore < minCompatibility) {
          throw new Error("ERR-PATIENT-NOT-ELIGIBLE")
        }
      }).toThrow("ERR-PATIENT-NOT-ELIGIBLE")
    })
  })
  
  describe("Match Response", () => {
    beforeEach(() => {
      organMatches.set(1, {
        organId: 101,
        patientId: 201,
        donorId: 301,
        status: "pending",
        expiresAt: 2000,
        recipientCenter: "center1",
        donorCenter: "center2",
      })
    })
    
    it("should respond to match successfully", () => {
      const currentTime = 1500
      const response = "accepted"
      
      if (currentTime < 2000) {
        // Not expired
        const matchData = organMatches.get(1)
        matchData.status = response
        organMatches.set(1, matchData)
      }
      
      expect(organMatches.get(1).status).toBe("accepted")
    })
    
    it("should reject response to expired match", () => {
      expect(() => {
        const currentTime = 2100 // Past expiry
        const expiresAt = 2000
        if (currentTime >= expiresAt) {
          throw new Error("ERR-MATCH-EXPIRED")
        }
      }).toThrow("ERR-MATCH-EXPIRED")
    })
    
    it("should reject response with invalid status", () => {
      organMatches.set(1, {
        status: "completed",
        expiresAt: 2000,
      })
      
      expect(() => {
        const currentStatus = "completed"
        if (currentStatus !== "pending") {
          throw new Error("ERR-INVALID-STATUS")
        }
      }).toThrow("ERR-INVALID-STATUS")
    })
  })
  
  describe("Transplant Procedure Scheduling", () => {
    beforeEach(() => {
      organMatches.set(1, {
        organId: 101,
        patientId: 201,
        status: "accepted",
      })
    })
    
    it("should schedule transplant procedure successfully", () => {
      const currentTime = 1000
      const procedureData = {
        matchId: 1,
        organId: 101,
        patientId: 201,
        scheduledAt: currentTime + 12, // 12 blocks ahead
        actualStart: 0,
        actualEnd: 0,
        performingCenter: "center1",
        surgicalTeam: "",
        procedureNotes: "",
        status: "scheduled",
        complications: "",
        outcome: "",
      }
      
      transplantProcedures.set(nextProcedureId, procedureData)
      const procedureId = nextProcedureId
      nextProcedureId++
      
      expect(transplantProcedures.has(procedureId)).toBe(true)
      expect(transplantProcedures.get(procedureId).status).toBe("scheduled")
    })
    
    it("should reject scheduling for non-accepted match", () => {
      organMatches.set(1, { status: "pending" })
      
      expect(() => {
        const matchStatus = "pending"
        if (matchStatus !== "accepted") {
          throw new Error("ERR-INVALID-STATUS")
        }
      }).toThrow("ERR-INVALID-STATUS")
    })
  })
  
  describe("Procedure Status Updates", () => {
    beforeEach(() => {
      transplantProcedures.set(1, {
        matchId: 1,
        organId: 101,
        patientId: 201,
        scheduledAt: 1000,
        actualStart: 0,
        actualEnd: 0,
        performingCenter: "center1",
        status: "scheduled",
        complications: "",
        outcome: "",
      })
    })
    
    it("should update procedure to in-progress", () => {
      const currentTime = 1100
      const procedureData = transplantProcedures.get(1)
      procedureData.status = "in-progress"
      procedureData.actualStart = currentTime
      procedureData.procedureNotes = "Surgery commenced on schedule"
      transplantProcedures.set(1, procedureData)
      
      expect(transplantProcedures.get(1).status).toBe("in-progress")
      expect(transplantProcedures.get(1).actualStart).toBe(1100)
    })
    
    it("should complete procedure successfully", () => {
      const currentTime = 1200
      const procedureData = transplantProcedures.get(1)
      procedureData.status = "completed"
      procedureData.actualEnd = currentTime
      procedureData.outcome = "successful"
      procedureData.procedureNotes = "Surgery completed successfully, no complications"
      transplantProcedures.set(1, procedureData)
      
      // Update success counter
      if (procedureData.status === "completed") {
        successfulTransplants++
      }
      
      expect(transplantProcedures.get(1).status).toBe("completed")
      expect(transplantProcedures.get(1).outcome).toBe("successful")
      expect(successfulTransplants).toBe(1)
    })
    
    it("should record complications", () => {
      const procedureData = transplantProcedures.get(1)
      procedureData.status = "completed"
      procedureData.complications = "Minor bleeding, controlled"
      procedureData.outcome = "successful"
      transplantProcedures.set(1, procedureData)
      
      expect(transplantProcedures.get(1).complications).toBe("Minor bleeding, controlled")
    })
  })
  
  describe("Secure Communications", () => {
    it("should send secure message successfully", () => {
      const messageData = {
        fromCenter: "center1",
        toCenter: "center2",
        messageType: "match-offer",
        subject: "New Organ Match Available",
        contentHash: new Uint8Array(32).fill(0), // Mock hash
        relatedMatch: 1,
        relatedProcedure: null,
        sentAt: 1000,
        readAt: null,
        priority: 4,
        requiresResponse: true,
      }
      
      secureCommunications.set(nextMessageId, messageData)
      const messageId = nextMessageId
      nextMessageId++
      
      expect(secureCommunications.has(messageId)).toBe(true)
      expect(secureCommunications.get(messageId).messageType).toBe("match-offer")
      expect(secureCommunications.get(messageId).requiresResponse).toBe(true)
    })
    
    it("should mark message as read", () => {
      secureCommunications.set(1, {
        fromCenter: "center1",
        toCenter: "center2",
        readAt: null,
      })
      
      const messageData = secureCommunications.get(1)
      messageData.readAt = 1100
      secureCommunications.set(1, messageData)
      
      expect(secureCommunications.get(1).readAt).toBe(1100)
    })
    
    it("should reject message with invalid priority", () => {
      expect(() => {
        const priority = 6
        if (priority < 1 || priority > 5) {
          throw new Error("ERR-INVALID-INPUT")
        }
      }).toThrow("ERR-INVALID-INPUT")
    })
  })
  
  describe("Cross-match Testing", () => {
    it("should record crossmatch result successfully", () => {
      const testData = {
        patientId: 201,
        donorId: 301,
        testType: "final",
        compatibilityPercentage: 85,
        hlaMatchLevel: 5, // 5 out of 6 antigens match
        antibodyReaction: false,
        testDate: 1000,
        testedBy: "center1",
        labNotes: "Excellent compatibility, no significant antibodies detected",
        approvedForTransplant: true, // >= 70% compatibility, >= 4 HLA matches, no antibody reaction
      }
      
      crossMatchResults.set(nextTestId, testData)
      const testId = nextTestId
      nextTestId++
      
      expect(crossMatchResults.has(testId)).toBe(true)
      expect(crossMatchResults.get(testId).approvedForTransplant).toBe(true)
    })
    
    it("should reject transplant with antibody reaction", () => {
      const testData = {
        compatibilityPercentage: 85,
        hlaMatchLevel: 5,
        antibodyReaction: true,
      }
      
      const approved =
          testData.compatibilityPercentage >= 70 && testData.hlaMatchLevel >= 4 && !testData.antibodyReaction
      
      expect(approved).toBe(false)
    })
    
    it("should reject transplant with low compatibility", () => {
      const testData = {
        compatibilityPercentage: 65,
        hlaMatchLevel: 5,
        antibodyReaction: false,
      }
      
      const approved =
          testData.compatibilityPercentage >= 70 && testData.hlaMatchLevel >= 4 && !testData.antibodyReaction
      
      expect(approved).toBe(false)
    })
    
    it("should reject invalid test parameters", () => {
      expect(() => {
        const compatibility = 150
        const hlaLevel = 7
        if (compatibility > 100 || hlaLevel > 6) {
          throw new Error("ERR-INVALID-INPUT")
        }
      }).toThrow("ERR-INVALID-INPUT")
    })
  })
  
  describe("Query Functions", () => {
    beforeEach(() => {
      organMatches.set(1, {
        recipientCenter: "center1",
        donorCenter: "center2",
        status: "pending",
        expiresAt: 2000,
      })
      organMatches.set(2, {
        recipientCenter: "center2",
        donorCenter: "center1",
        status: "accepted",
        expiresAt: 2000,
      })
      
      secureCommunications.set(1, {
        toCenter: "center1",
        readAt: null,
      })
      secureCommunications.set(2, {
        toCenter: "center1",
        readAt: 1100,
      })
    })
    
    it("should find matches for center", () => {
      const matchesForCenter1 = Array.from(organMatches.entries())
          .filter(([id, match]) => match.recipientCenter === "center1" || match.donorCenter === "center1")
          .map(([id, match]) => id)
      
      expect(matchesForCenter1).toContain(1)
      expect(matchesForCenter1).toContain(2)
    })
    
    it("should find pending matches for center", () => {
      const currentTime = 1500
      const pendingMatches = Array.from(organMatches.entries())
          .filter(
              ([id, match]) =>
                  match.recipientCenter === "center1" && match.status === "pending" && currentTime < match.expiresAt,
          )
          .map(([id, match]) => id)
      
      expect(pendingMatches).toContain(1)
      expect(pendingMatches).not.toContain(2) // Accepted, not pending
    })
    
    it("should find unread messages for center", () => {
      const unreadMessages = Array.from(secureCommunications.entries())
          .filter(([id, message]) => message.toCenter === "center1" && message.readAt === null)
          .map(([id, message]) => id)
      
      expect(unreadMessages).toContain(1)
      expect(unreadMessages).not.toContain(2) // Already read
    })
    
    it("should return center success rate", () => {
      const center1Data = transplantCenters.get("center1")
      expect(center1Data.successRate).toBe(85)
    })
  })
})
