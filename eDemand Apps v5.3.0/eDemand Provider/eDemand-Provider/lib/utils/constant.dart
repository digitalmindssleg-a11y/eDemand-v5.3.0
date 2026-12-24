const String appName = 'eDemand Provider';

const String domain = 'PLACE_YOUR_DOMAIN_URL_HERE';

const String baseUrl = "$domain/partner/api/v1/";

const String microsoftClarityProjectId = '';

const bool showCompanyLogoOnSplash = true;

//if you do not want user to select another country rather than default country,
//then make below variable true
const bool allowOnlySingleCountry = false;

const String defaultDateFormat = "dd/MM/yyyy";
const bool defaultUse24HourFormat = false;

// Defaults until `get_country_settings` loads; FetchCountrySettingsCubit then
// overwrites them with the provider's country format.
Map<String, dynamic> dateAndTimeSetting = {
  "dateFormat": defaultDateFormat,
  "use24HourFormat": defaultUse24HourFormat,
};
