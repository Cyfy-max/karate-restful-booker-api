@booking @e2e
Feature: Booking lifecycle end-to-end

  Background:
    * def auth = callonce read('classpath:helpers/create-token.feature')
    * def token = auth.token

  @smoke @positive
  Scenario: A newly created booking can be read back by its id
    * def created = call read('classpath:helpers/create-booking.feature')
    * def bookingId = created.bookingId
    * def booking = created.createdBooking
    Given url bookingUrl + '/' + bookingId
    When method get
    Then status 200
    And match responseType == 'json'
    And match response.firstname == booking.firstname
    And match response.lastname == booking.lastname
    And match response.totalprice == booking.totalprice
    And match response.depositpaid == booking.depositpaid
    And match response.bookingdates.checkin == booking.bookingdates.checkin
    And match response.bookingdates.checkout == booking.bookingdates.checkout

  @positive
  Scenario: A booking can be created from a named payload template
    * def created = call read('classpath:helpers/create-booking.feature') { payloadKey: 'validPremium' }
    * def bookingId = created.bookingId
    Given url bookingUrl + '/' + bookingId
    When method get
    Then status 200
    And match response.firstname == 'Alice'
    And match response.lastname == 'Wonderland'
    And match response.totalprice == 499
    And match response.depositpaid == true

  @positive
  Scenario: A newly created booking shows up in the booking id collection
    * def created = call read('classpath:helpers/create-booking.feature')
    * def bookingId = created.bookingId
    Given url bookingUrl
    When method get
    Then status 200
    And match responseType == 'json'
    And match response[*].bookingid == '#[] #number'
    And match response[*].bookingid contains bookingId

  # The public deployment answers 403 for booking updates and deletes, so
  # these two scenarios are bound to the `local` environment. They run with
  #   mvn test -Dkarate.env=local
  # against a restful-booker instance started locally.
  @mutating @positive @env=local
  Scenario: An existing booking can be updated
    * def created = call read('classpath:helpers/create-booking.feature')
    * def bookingId = created.bookingId
    Given url bookingUrl + '/' + bookingId
    And header Cookie = 'token=' + token
    And header Content-Type = 'application/json'
    And request
      """
      {
        firstname: 'Jim',
        lastname: 'Brown',
        totalprice: 250,
        depositpaid: false,
        bookingdates: { checkin: '2024-01-01', checkout: '2024-01-08' }
      }
      """
    When method put
    Then status 200
    # the change has to be visible when the booking is read again
    Given url bookingUrl + '/' + bookingId
    When method get
    Then status 200
    And match response.totalprice == 250
    And match response.depositpaid == false
    And match response.bookingdates.checkout == '2024-01-08'

  @mutating @positive @env=local
  Scenario: An existing booking can be deleted
    * def created = call read('classpath:helpers/create-booking.feature')
    * def bookingId = created.bookingId
    Given url bookingUrl + '/' + bookingId
    And header Cookie = 'token=' + token
    When method delete
    Then status 201
    # the booking must be gone after the delete
    Given url bookingUrl + '/' + bookingId
    When method get
    Then status 404
    And match response == 'Not Found'
