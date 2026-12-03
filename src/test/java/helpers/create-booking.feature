Feature: Create Booking

  # Reusable helper that creates a booking and hands the created resource back
  # to the calling scenario. Unlike the token helper this one is NOT cached,
  # every caller gets its own booking so that scenarios stay independent.
  #
  #   * def created = call read('classpath:helpers/create-booking.feature')
  #   * def bookingId = created.bookingId
  #
  # An optional `payloadKey` argument selects another payload from
  # data/booking-payloads.json:
  #
  #   * def created = call read('classpath:helpers/create-booking.feature') { payloadKey: 'validPremium' }

  Scenario: Create a booking and return its id
    * def payloads = read('classpath:data/booking-payloads.json')
    * def key = karate.get('payloadKey') == null ? 'valid' : karate.get('payloadKey')
    * def bookingPayload = payloads[key]

    Given url bookingUrl
    And header Content-Type = 'application/json'
    And request bookingPayload
    When method post
    Then status 200
    And match responseType == 'json'
    And match response.bookingid == '#number'
    And match response.booking.firstname == bookingPayload.firstname
    And match response.booking.lastname == bookingPayload.lastname
    And match response.booking.totalprice == bookingPayload.totalprice
    And match response.booking.depositpaid == bookingPayload.depositpaid

    * def bookingId = response.bookingid
    * def createdBooking = response.booking
    * def payloadUsed = bookingPayload
