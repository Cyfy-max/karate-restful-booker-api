@booking @validation
Feature: Booking request validation

  Background:
    * def payloads = read('classpath:data/booking-payloads.json')

  @negative
  Scenario Outline: A payload without the mandatory fields is rejected
    Given url bookingUrl
    And header Content-Type = 'application/json'
    And request payloads[payloadKey]
    When method post
    # known API quirk: the service answers 500 instead of a 400 with details
    Then match responseStatus == 500
    And match responseType == 'string'
    And match response == 'Internal Server Error'

    Examples:
      | payloadKey           | description                        |
      | missingFirstName     | firstname is not part of the body  |
      | missingLastName      | lastname is not part of the body   |
      | nullFirstName        | firstname is explicitly null       |
      | missingBookingDates  | bookingdates is not part of body   |
      | bookingDatesAsArray  | bookingdates sent as an array      |
      | emptyPayload         | an empty json object               |

  @negative
  Scenario: An unknown booking id is reported as not found
    Given url bookingUrl + '/99999999'
    When method get
    Then match responseStatus == 404
    And match response == 'Not Found'

  @negative
  Scenario: A booking cannot be deleted without a token
    Given url bookingUrl + '/99999999'
    When method delete
    # the delete endpoint requires the token, without it the request is
    # rejected with 403. on the public deployment every delete is rejected,
    # with or without a token
    Then match responseStatus == 403
    And match response == 'Forbidden'

  @quarantine @positive
  Scenario Outline: The API accepts payloads that should have been rejected
    Given url bookingUrl
    And header Content-Type = 'application/json'
    And request payloads[payloadKey]
    When method post
    # these cases document real defects of the public API, they are tracked
    # as product bugs rather than asserted as correct behaviour
    Then match responseStatus == 200
    And match response.bookingid == '#number'
    And match response.booking.totalprice == payloads[payloadKey].totalprice

    Examples:
      | payloadKey           | description                                       |
      | negativeTotalPrice   | a negative total price is stored as sent          |
      | checkoutBeforeCheckin | checkout earlier than checkin is stored as sent   |

  # the public deployment stores the booking and echoes it back, the reference
  # implementation cannot parse the date and answers with a plain error
  # message instead, so these cases are bound to the public deployment
  @quarantine @positive @envnot=local
  Scenario Outline: The API accepts a booking with an unparsable date
    Given url bookingUrl
    And header Content-Type = 'application/json'
    And request payloads[payloadKey]
    When method post
    # known API defect: the date is not validated and the booking is stored
    # as it was sent
    Then match responseStatus == 200
    And match response.bookingid == '#number'
    And match response.booking.totalprice == payloads[payloadKey].totalprice

    Examples:
      | payloadKey          | description                            |
      | invalidCheckinDate  | a non ISO checkin date is stored as sent |
      | invalidCheckoutDate | an impossible checkout date is stored as sent |
